#!/usr/bin/env bash
# The cases of group `run`, chunk 9 — the last chunk, where a new `run#` case goes (issue #1106's rule: a chunk is a
# consecutive slice of the group in the suite's order, so nothing has to be decided about where a case belongs).
#
# It exists because `run-8.sh` reached 1 272 lines against the 1 200 the chunk rule holds a case file to: `#1266`'s two
# cases below, the arm that answers nothing twice and the run ended in its cut gate, are what carried it past the bound,
# and `driver#theGroupIsCutIntoChunksItCanBeReadIn` reddens on exactly that (`the chunk tools/loop/tests/cases/run-8.sh
# is 1 259 lines, past the 1 200 its cut is bounded by`).
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source.
loop_shell_cases() {
  printf '%s\n' 'run#childClaimWithoutCommitIsACut'
  printf '%s\n' 'run#anItemAnsweredMidRunIsWorkedByTheSameRun'
  printf '%s\n' 'run#aPersonMovedItemIsWorkedBeforeTheQueueHead'
  printf '%s\n' 'run#theTickPicksTheFirstReadyItem'
  printf '%s\n' 'run#aRoundThatAnsweredNothingTwiceLeavesACleanTree'
  printf '%s\n' 'run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound'
  printf '%s\n' 'run#aRefusedEndItemCommitIsNamedByTheRun'
  printf '%s\n' 'run#theEmptyAnswerArmIsTheChildsOwnBody'
  printf '%s\n' 'run#thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies'
  printf '%s\n' 'run#aLandedItemIsTheForgesMerge'
  printf '%s\n' 'run#theForgeMergesTheVerifiedPullRequest'
  printf '%s\n' 'run#aRebaseMarksTheGateEvidenceStale'
  printf '%s\n' 'run#aBoundaryWithoutAReadingKeepsItsQueue'
  printf '%s\n' 'run#theStartNamesTheBoundaryThatOfferedIt'


  printf '%s\n' 'run#aSettledRequestIsNotRebased'
  printf '%s\n' 'run#aCreatedChangeIsCommittedWithTheItem'
  printf '%s\n' 'run#theRestoreReadsTheProjectTreeNotThePatch'
  printf '%s\n' 'run#anIgnoredPathTheRoundDidNotWriteStands'
  printf '%s\n' 'run#theBaseAheadOfItsRemoteIsRefused'
  printf '%s\n' 'run#theItemsOwnChangeCopyIsNotDirt'
  printf '%s\n' 'run#aBoundEndedChildWithCommitsEndsDone'
  printf '%s\n' 'run#aChildTheRunEndedLeavesItsTreeCommitted'
  printf '%s\n' 'run#aConflictingStandingRequestIsRebasedAtTheBoundary'
  printf '%s\n' 'run#aMergeableRequestBehindTheBaseIsBroughtUpToDate'
  printf '%s\n' 'run#aRunFaultBlockAsksNoQuestion'
  printf '%s\n' 'run#aChangeEmptiedUnderTheRunIsNamed'
}

case_run_aRoundThatAnsweredNothingTwiceLeavesACleanTree() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status f tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # One retry and no delay: the arm under test is the spend of that retry, not the wait before it.
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=1/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS=0/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  grep -qx 'LOOP_RETRY_MAX=1' "$conf" || fail "this case could not record one retry in loop.conf"
  # The run reads the profile the case wrote, and not the project's own (issue #1237): a budget left at the project's
  # value spends no retry here, so the arm under test is never reached.
  export LOOP_CONF="$conf"
  # The round leaves the work its own commit cannot take — the refusing `pre-commit` hook `run-5.sh` already uses for
  # that shape — and answers nothing, so `end-item` returns with the tree dirty and `HEAD` still at the base, and the
  # retried child is started over the round's own work.
  stub_write "$d" '' 'VERDICT: PASS' \
    'h=$(git rev-parse --git-path hooks); mkdir -p "$h"; printf "#!/bin/sh\nexit 1\n" > "$h/pre-commit"; chmod +x "$h/pre-commit"'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure: $out"
  f=$(state_file "$p"); tree="$p/.pi/worktrees/loop"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  # The empty answer is spent on a second attempt, and that second silence is the stop the run records.
  assert_eq "2" "$(grep -c '^prompt: worker-prompt' "$PI_STUB_LOG" || true)" \
    "the empty answer spends the recorded retry and no third child is started: $out"
  assert_contains "$out" "asked once more from the tree it stands in (retry 1 of 1)" \
    "the retry names the phase it asks again and the attempt it spent"
  # The work the round left is written down as the arm that ends on the silence is reached, and never twice: an item
  # this run already kept is not written again (issue #664).
  [ -f "$patch" ] || fail "the round's work was discarded without a record: $out"
  assert_contains "$(cat "$patch")" "demo-fix.txt" "the patch carries the work the round left staged"
  assert_eq "1" "$(grep -c '^# the work #21 left in' "$patch" || true)" \
    "and the record it carries is written once"
  # …and the tree the arm leaves carries none of it, so no later start can be refused for the round's own work: this is
  # the reading the whole item is about.
  assert_eq "" "$(git -C "$tree" status --porcelain)" "the retried start meets no work of this round's own"
  assert_not_contains "$out" "the worktree is not clean" "so no start is refused for the round's own dirt"
  # The silence is the run's own stop and not the item's block (issue #970), so the item stays for the next round to
  # pick — and what that round would have met is the dirt this case proves is gone.
  assert_eq "0" "$(jq -r '.items | length' "$f")" \
    "the item is left for the next round, not blocked over dirt this round left"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$f")" "the child could not start" \
    "and the stop names the silence, never a tree the run could not accept"
  assert_eq "" "$(git -C "$p" status --porcelain)" "and the case leaves no dirt of its own in the project"
}

case_run_aRunEndedDuringItsCutGateEndsItAndRecordsTheBound() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture turn_fixture action pid run_pid i status out f gate gate_pid
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  # The same shape `run#aCutRunsItsGateOnTheKeptWork` reaches: the worker crosses the ceiling, the one continuation is
  # ended at the turn bound, and the item ends cut on the tree both children wrote into.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_CHILD_TURNS_MAX_WORKER=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\nLOOP_CHILD_TURNS_MAX_WORKER=3\n' >> "$conf"
  # The run's own gate, as the profile names it: it writes its own pid and then stands, so this case can tell whether it
  # is still there after the run that started it has gone. Nothing else in the case can say that — an item whose gate
  # was ended mid-run records what the run wrote about it, and no gate line of its own.
  gate="$d/cut-gate.sh"
  cat > "$gate" <<'GATE'
#!/usr/bin/env bash
printf '%s\n' "$$" > "$CUT_GATE_PID"
sleep 300
GATE
  chmod +x "$gate" || fail "this case could not write the gate stub"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
  export CUT_GATE_PID="$d/cut-gate.pid"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  turn_fixture="$d/turns.jsonl"
  cat > "$turn_fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":175000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":175000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":175000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'the work the bound ended\n' > demo-fix.txt
    ;;
  worker-prompt-continuation.md)
    cat "$turn_fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    printf 'and the work the continuation added\n' > demo-fix-2.txt
    ;;
  worker-prompt-review.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  # The child is held on the fifo as the cut cases hold it, so no child ends before the bound the case is about.
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  # The signal is saved for the moment the run's gate on the kept work is already running: that is the state the item
  # was filed from, a run ended with a gate of its own alive beside it.
  for i in $(seq 1 900); do
    [ -s "$CUT_GATE_PID" ] && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  [ -s "$CUT_GATE_PID" ] || { out=$(cat "$d/out"); fail "the run reached no gate on the work its cut kept, so the case has nothing to signal into: $out"; }
  gate_pid=$(cat "$CUT_GATE_PID")
  # The run's own pid, read from the record it wrote about itself: `$pid` is the subshell this case started, and a
  # signal to it leaves the run it holds standing.
  f=$(state_file "$p")
  run_pid=""
  for i in $(seq 1 300); do
    run_pid=$(jq -r '.run.ownerPid // ""' "$f" 2>/dev/null)
    [ -n "$run_pid" ] && break
    sleep 0.1
  done
  case "$run_pid" in ''|*[!0-9]*) fail "the run recorded no pid of its own, so this case has nothing to signal" ;; esac
  # The run alone and not its group: a gate that survives because the case signalled it itself would measure nothing.
  kill -TERM "$run_pid" 2>/dev/null || fail "this case could not signal the run it started"
  # And then the grace a harness gives a run before the signal no trap can catch: one that left on its TERM is gone
  # inside it, one that deferred that trap through its gate is ended hard here — the state this item was filed from.
  for i in $(seq 1 200); do kill -0 "$run_pid" 2>/dev/null || break; sleep 0.1; done
  kill -KILL "$run_pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  # The bound the run owes is written before it goes, so the gate has a moment to leave the way the child does (a group
  # signal, then the grace `loop_end_group` allows) between the run's exit and this reading.
  for i in $(seq 1 60); do kill -0 "$gate_pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$gate_pid" 2>/dev/null; then
    kill -KILL -"$gate_pid" 2>/dev/null || kill -KILL "$gate_pid" 2>/dev/null || true
    fail "the gate the run started was still running after the run that started it had gone — a gate outliving its run is the load this item is filed about (issue #1266): $out"
  fi
  assert_eq "0" "$(grep -c 'LOOP-GATE:' "$d/out" || true)" \
    "the case measured a run ended inside its gate, not a gate that returned a line of its own: $out"
  f=$(state_file "$p")
  assert_contains "$(run_stop_reason "$f")" "SIGTERM" \
    "the run's own record names the signal it took rather than a finished run's reason"
  assert_eq "bound" "$(jq -r '.items[0].cutGate.result // ""' "$f")" \
    "the item's record says what became of the gate it was in — the bound — instead of carrying no gate result at all"
  assert_contains "$(jq -r '.items[0].cutGate.log // ""' "$f")" "cut-gate.log" \
    "and names the log the gate it ended was writing, which is the tree nobody measured"
  return 0
}
case_run_aRefusedEndItemCommitIsNamedByTheRun() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out f note tree
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The project's own `pre-commit` hook refuses both of `end-item`'s commits, so the child's work stays staged with
  # HEAD at the run's base — the shape a tree with nothing to commit has, unless the run reads the commit's status
  # (issue #1264). The item's report claims a close, so every arm that follows is reached on it.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'h=$(git rev-parse --git-path hooks); mkdir -p "$h"; printf "#!/bin/sh\nexit 1\n" > "$h/pre-commit"; chmod +x "$h/pre-commit"'
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1)
  f=$(state_file "$p"); tree="$p/.pi/worktrees/loop"; note=$(jq -r '.items[0].note // ""' "$f")
  # The run's own step names the commit that did not land, and the head it left — the two facts a reader needs to
  # tell a refused commit from a tree the child never touched.
  # `end-item`'s own refusal is `loop_die`'s status (`LOOP_USAGE`, `tools/loop/lib.sh:21`), so the number the run
  # quotes is the exit code it read and not one it invented.
  assert_contains "$out" "end-item's commit was refused (status 2)" \
    "the run's step names the commit the project's hook refused: $out"
  assert_matches "$out" "the tree stands uncommitted at HEAD [0-9a-f]{12} \\(base [0-9a-f]{12}\\)" \
    "and names the head it left beside the base the tree never moved from"
  assert_not_contains "$out" "end-item returned" \
    "no arm reports the refused commit as one the run made"
  # The item's own note carries the refusal, so the escalation a person reads names the cause and not only the
  # absence of a commit.
  assert_contains "$note" "end-item's commit was refused" "the item's note carries the refusal its tree met"
  # The work itself is kept where the run keeps work it could not commit: nothing is discarded because a hook is the
  # project's (issue #173).
  assert_contains "$(git -C "$tree" status --porcelain 2>/dev/null)" "demo-fix.txt" \
    "and the work the hook refused is still the tree's, not silently dropped"
  assert_eq "" "$(git -C "$p" status --porcelain)" "the case leaves no dirt of its own in the project"
}

case_run_theEmptyAnswerArmIsTheChildsOwnBody() {
  # files: tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/layout.tsv tools/loop/leftovers.sh tools/loop/phases.tsv tools/loop/prompts/ tools/loop/run.sh tools/loop/shared.tsv tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # The answer the run asks for once more when the change child exited 0 and wrote no line it reads is one body in the
  # file its `phases.tsv` row names (issue #1228), the way the pre-screen, the worktree, the worker and the continuation
  # arms were lifted before it (#1183, #1185, #1226, #1227). The `item` row at order 6 has named `child.sh` since #1183
  # while the body stood in the entry, and the entry keeps the `progress item` site that reports the phase.
  #
  # The case enters the run at that arm: the change child answers with nothing at all over a tree it moved, so the arm
  # asks the phase once more, and what it left is read — the prompt it rendered, the report the second child wrote, the
  # step it ended on — beside the declarations that keep the body where the row says it is.
  local d p out f log arm entry owner
  # The body stands where its row says it is before the run is paid for: the two names are the file's, the entry enters
  # each once, and the three declarations name the file that holds them.
  arm="$LOOP_ENGINE/child.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^empty_answer_prep\(\)' "$arm")" \
    "the guards and the tree are read by a function of the file its row names"
  assert_eq "1" "$(grep -c -E '^empty_answer_phase\(\)' "$arm")" "and so is the child it asks once more"
  assert_eq "1" "$(grep -c -x '  empty_answer_prep' "$entry")" "the entry enters the first through one call"
  assert_eq "1" "$(grep -c -x '    empty_answer_phase' "$entry")" "and the second through one call of its own"
  owner=$(awk -F'\t' '$1 == "item" && $6 == "6" { print $2 }' "$LOOP_ENGINE/phases.tsv")
  assert_eq "child.sh" "$owner" "the retry's row names the file that performs it"
  assert_contains "$(awk -F'\t' '$1 == "child.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "empty_answer_prep" \
    "and the layout row owns the names the bodies define"
  assert_contains "$(awk -F'\t' '$1 == "child.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "empty_answer_phase" \
    "both of them"
  assert_eq "child.sh run.sh" "$(awk -F'\t' '$1 == "empty_answer_prep" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The silence is the change child's and the answer is the retry's: the two roles are staged apart, because the second
  # answer is the one the item is read from.
  export PI_STUB_REPORT_RETRY="$d/worker-report.txt"
  out=$( ( export PI_STUB_REPORT_WORKER=""; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run that asked the phase once more failed: $out"
  assert_contains "$out" "the change child answered nothing" \
    "the entry reports the phase the arm performs"
  [ -f "$p/.pi/issue-loop/items/21/worker-prompt-retry.md" ] || fail "the arm rendered no retry prompt"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" '{{' \
    "and every placeholder of it was filled"
  [ -f "$p/.pi/issue-loop/items/21/worker-report-retry.md" ] ||
    fail "the child the arm started wrote no report"
  f=$(state_file "$p")
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "the step the arm records is the retry's own: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-retry.md$' <<<"$log" || true)" \
    "and exactly one retry child was started from the tree the silence left"
  assert_eq "1" "$(grep -c '^prompt: worker-prompt.md$' <<<"$log" || true)" \
    "after the one change child that answered nothing"
}
case_run_thePreGateRoundAndTheCorrectiveRoundAreTheChildsOwnBodies() {
  # files: tools/loop/child.sh tools/loop/run.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/phases.tsv tools/loop/tests/loop-selftest.sh
  local arm entry owned shared_pg shared_cr
  # The round that reads the diff before the gate and the child it hands its findings to were the entry's own bodies
  # until #1229 and #1230: they stood in `run.sh` between the change child and the tail, which is why an item that
  # touched them read the whole entry to change a line. They are `child.sh`'s arms now, entered once each, and the
  # `item` row that owns them already named that file. This case reads the four declarations that keep them there, so
  # a later move has to move the row with it.
  arm="$LOOP_ENGINE/child.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^pre_gate_round\(\)' "$arm")" \
    "the round before the gate is a function of the file its row names"
  assert_eq "1" "$(grep -c -E '^corrective_round\(\)' "$arm")" "and so is the child it hands its findings to"
  assert_eq "1" "$(grep -c -x '    pre_gate_round' "$entry")" "the entry enters the first through one call"
  assert_eq "1" "$(grep -c -x '      corrective_round' "$entry")" "and the second through one call of its own"
  # The second call is decided on a value the first one leaves, so the two cannot be reordered without the case
  # noticing: `pre_gate_ready` is the round's own reading and the entry's own guard.
  assert_contains "$(grep -A1 -x '    pre_gate_round' "$entry")" 'if [ "$pre_gate_ready" -eq 1 ]; then' \
    "the corrective round is entered only when the round read a diff nothing refused"
  assert_eq "0" "$(awk -F'\t' '$2 == "run.sh"' "$LOOP_ENGINE/phases.tsv" | wc -l | tr -d ' ')" \
    "no phase row names the entry as its owner"
  owned=$(awk -F'\t' '$1 == "child.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")
  assert_contains "$owned" "pre_gate_round" "the layout row owns the first arm"
  assert_contains "$owned" "corrective_round" "and the second"
  shared_pg=$(awk -F'\t' '$1 == "pre_gate_round" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")
  shared_cr=$(awk -F'\t' '$1 == "corrective_round" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")
  assert_eq "child.sh run.sh" "$shared_pg" "the declaration names the file that assigns the first and the one that reads it"
  assert_eq "child.sh run.sh" "$shared_cr" "and the same for the second"
}
case_run_theTickPicksTheFirstReadyItem() {
  # files: tools/loop/state.sh tools/loop/core/ tools/tooling.json
  local st st2 out status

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
case_run_aPersonMovedItemIsWorkedBeforeTheQueueHead() {
  # files: tools/loop/state.sh tools/loop/core/ tools/loop/run.sh tools/loop/poll.sh tools/tooling.json
  local st out status
  # A person's act outranks the queue's order (issue #1344). The queue's order is this run's own guess; a decision a
  # person answered at 03:00 is not, and the item it answers is what the next child should work.
  st=$(new_project)
  init_state "$st" 3 90
  printf '%s' '[{"issue":21},{"issue":22},{"issue":23}]' | run_state "$st" queue >/dev/null
  assert_eq "21" "$(run_state "$st" tick --in-flight-max 0 --open-prs 0 2>/dev/null)" \
    "with nothing moved, the head of the queue is next"
  assert_eq "22" "$(run_state "$st" tick --in-flight-max 0 --open-prs 0 --moved 22 2>/dev/null)" \
    "an item a person moved is next, whatever the queue order says"
  # The set is the *order* of the ready items and never its membership: a held item is still skipped, so a person who
  # moved an item this run already holds does not get it worked twice.
  run_state "$st" start 22 --change fix-demo >/dev/null
  assert_eq "21" "$(run_state "$st" tick --in-flight-max 0 --open-prs 0 --moved 22 2>/dev/null)" \
    "a moved item the run already holds is skipped like any other held item"
  # The first moved item in queue order wins when more than one moved: the set says which items a person touched, and
  # the queue still decides between them.
  st2=$(new_project)
  init_state "$st2" 3 90
  printf '%s' '[{"issue":21},{"issue":22},{"issue":23}]' | run_state "$st2" queue >/dev/null
  assert_eq "22" "$(run_state "$st2" tick --in-flight-max 0 --open-prs 0 --moved 23,22 2>/dev/null)" \
    "the queue order still decides between two items a person moved"
  # A number the queue does not hold is not a candidate: the set cannot start an item the pre-screen left out.
  assert_eq "21" "$(run_state "$st" tick --in-flight-max 0 --open-prs 0 --moved 999 2>/dev/null)" \
    "a moved item outside the queue changes nothing"
  status=0
  out=$(run_state "$st" tick --in-flight-max 0 --open-prs 0 --moved "" 2>&1) || status=$?
  assert_eq "0" "$status" "an empty set is a set with nothing in it: $out"
  assert_eq "21" "$(printf '%s\n' "$out" | tail -1)" "and the head of the queue is next again"
}
case_run_childClaimWithoutCommitIsACut() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # a child that reports success and produces nothing: the wrapper must not close the item, and the block the claim
  # earns is a class of the run's own child rather than a finding about the item (issue #961)
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1)
  f=$(state_file "$p")
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the item was recorded"
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "a claim without a commit ends the attempt as a cut"
  assert_eq "uncommitted" "$(jq -r '.items[0].stopReason' "$f")" "and the record names the class that ended it"
  assert_contains "$(jq -r '.items[0].note' "$f")" "base commit" "the reason names what was missing"
  # …and a record that carries no outside-write reading keeps the sentence as it is (issue #983): the clause the
  # sibling case `run#anEmptyTreeWithAnOutsideWriteNamesThePaths` reads is a qualification, not a replacement, and a
  # child that wrote nowhere else must not be told its work is in the caller's tree.
  assert_not_contains "$(jq -r '.items[0].note' "$f")" "caller's tree" \
    "a child that wrote nothing outside its tree carries no claim about the caller's tree"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item was not closed"
}

# A block whose class is a fault of the run's own child asks nobody anything (issue #961): the child answered nothing,
# so nothing about the item was measured, and escalating it would spend a decision slot, a comment and a queue entry on
# a fork the item never posed.
case_run_aRunFaultBlockAsksNoQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The gate phase's child exits 0 and answers nothing, which the run classifies `child-failed`: a fault of the
  # run's own child, and no finding about the item.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  f=$(state_file "$p")
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "a block whose class is the run's own child ends the item as a cut"
  assert_eq "child-failed" "$(jq -r '.items[0].stopReason' "$f")" "and the record names the class that ended it"
  # No decision label, no comment and no queue entry: the class holds no question, so the run invents none.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "a run-fault block writes no decision label"
  assert_not_contains "$log" "retry the item, or abandon it" "and no comment invents the fork such a block leaves"
  assert_not_contains "$out" "retry the item, or abandon it" "and the run's own words carry no such question either"
}

# The forge is asked to merge the request the run opened, and the base is read back for it (issue #1349): the head CI
# validated is the one the merge takes, so the step runs after the local landing and never instead of it. The stub forge
# here is one that merges — the switch is a file in a copy of the scenario, so the fixture the suite reads is never
# written — and it moves the very base the case then fetches.
case_run_aLandedItemIsTheForgesMerge() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/close-arm.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/issues/tests/fixtures/gh tools/pi-child-events.sh tools/tooling.json
  local d p out record merge_sha landed
  d=$(scratch); p=$(new_project)
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  record="$(dirname "$(state_file "$p")")/run-events.jsonl"
  merge_sha=$(jq -r 'select(.kind == "pr-merged") | .commit // empty' "$record" | tail -1)
  [ -n "$merge_sha" ] || fail "the run recorded no merge the forge made: $(cat "$out")"
  # The landing is the forge's, and the three fields every closure reports name it (issue #1351): the base's tip, the
  # commit the closure claims and the branch it released are one fact, not three.
  assert_eq "$merge_sha" "$(git -C "$p" rev-parse main)" \
    "the base's tip is the merge the forge reported"
  assert_eq "$merge_sha" "$(jq -r '.items[0].merged.sha // ""' "$(state_file "$p")")" \
    "and the closure names that commit as the landing"
  assert_eq "" "$(git -C "$p" branch --list 'fix/issue-*' --format='%(refname:short)')" \
    "with no branch of the run's left behind"
  assert_contains "$(cat "$d/gh.log")" "pr merge" "the forge was asked to merge, which is the only road in"
  assert_contains "$(jq -r '.items[0].merged.branch // ""' "$(state_file "$p")")" "fix/issue-21" \
    "and the record names the branch the landing consumed"
}

case_run_theForgeMergesTheVerifiedPullRequest() {
  # files: tools/loop/close-arm.sh tools/loop/run.sh tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/tests/fixtures/scenarios/one/ tools/issues/tests/fixtures/gh tools/tooling.json tools/pi-child-events.sh
  local d p origin out record commit branch
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base where a person left it"
  export GH_STUB_DIR="$d/forge" GH_STUB_REPO="$p"
  cp -R "$(scenario one)/." "$GH_STUB_DIR/" || fail "could not copy the scenario into the case's own stub dir"
  : > "$GH_STUB_DIR/forge-merge"
  stub_success "$d"
  out="$d/run.txt"
  run_loop "$p" --items 1 --minutes 90 --review on --push yes --open-pr yes >"$out" 2>&1 \
    || fail "the run itself failed: $(cat "$out")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on the landing it made"
  assert_contains "$(cat "$GH_STUB_RECORD")" "pr merge 41 --squash" \
    "the run asks the forge to merge the request its own step opened, on the number it answered"
  record="$(dirname "$(state_file "$p")")/run-events.jsonl"
  [ -f "$record" ] || fail "the run wrote no record at $record"
  commit=$(jq -r 'select(.kind == "pr-merged") | .commit' "$record" | head -1)
  [ -n "$commit" ] && [ "$commit" != "null" ] || fail "the record names no merge commit: $(cat "$record")"
  assert_eq "$(git -C "$p" rev-parse origin/main)" "$commit" \
    "the base's fetched tip is the commit the forge reports as the request's merge"
  assert_eq "forge" "$(jq -r 'select(.kind == "pr-merged") | .landing' "$record" | head -1)" \
    "and the record says which of the two landings the base carries"
  assert_eq "41" "$(jq -r 'select(.kind == "pr-merged") | .number | tostring' "$record" | head -1)" \
    "on the number the forge answered the creation with"
  branch=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  assert_eq "$(git -C "$p" rev-parse main)" "$(jq -r '.items[0].merged.sha' "$(state_file "$p")")" \
    "the local landing is still the commit the closure reports, and $branch is the branch it consumed"
}

case_run_aRebaseMarksTheGateEvidenceStale() {
  # files: tools/loop/worktree.sh tools/loop/leftovers.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A rebase rewrites the commits a gate read, so the gate evidence the branch's archived change carries no longer
  # describes the tree the base receives (issue #1482). The rebase writes that record onto the branch and names the
  # evidence it invalidated; the landing reads no verdict from that evidence any more.
  local p w branch red out record
  p=$(new_project); w="$p/.pi/worktrees/loop"
  branch=fix/issue-24-a-rebased-branch
  red=fix/issue-25-a-rebased-red-branch
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "the worktree could not be created"
  git -C "$w" checkout -q -b "$branch" >/dev/null 2>&1 || fail "the item's branch could not be made"
  mkdir -p "$w/openspec/changes/archive/2026-01-01-fix-a-rebased-branch/evidence"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-01-fix-a-rebased-branch/proposal.md"
  printf '<testsuite name=\"demo\" tests=\"2\" failures=\"0\" errors=\"0\"></testsuite>\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-a-rebased-branch/evidence/TEST-demo.xml"
  printf 'the change\n' > "$w/demo.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -qm 'fix: the change (#24)' >/dev/null 2>&1 \
    || fail "could not commit the item's change"
  assert_eq "adoptable" "$(run_worktree "$p" branch-state 24 "$branch" 2>/dev/null | cut -f1)" \
    "the branch is adoptable on the gate evidence before the base moves"
  # A red gate record is the same fact with the other verdict.
  git -C "$w" checkout -q -b "$red" main >/dev/null 2>&1 || fail "could not make the red branch"
  mkdir -p "$w/openspec/changes/archive/2026-01-02-fix-a-red-branch/evidence"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-02-fix-a-red-branch/proposal.md"
  printf 'LOOP-GATE: tests=5 failures=1 errors=0\n' \
    > "$w/openspec/changes/archive/2026-01-02-fix-a-red-branch/evidence/gate-red.log"
  printf 'the red change\n' > "$w/red.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -qm 'fix: the red change (#25)' >/dev/null 2>&1 \
    || fail "could not commit the red change"
  assert_eq "gate-red" "$(run_worktree "$p" branch-state 25 "$red" 2>/dev/null | cut -f1)" \
    "the red branch names its red gate before the base moves"
  # The base moves under both branches, which is what a boundary rebase repairs.
  printf 'the base moved\n' > "$p/base.txt"
  git -C "$p" add base.txt >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -qm 'the base moved' >/dev/null 2>&1
  git -C "$w" checkout -q "$branch" >/dev/null 2>&1 || fail "the green branch could not be checked out for the rebase"
  out=$(run_worktree "$p" rebase-onto 24 "$branch" main 2>&1)
  assert_eq "0" "$?" "the branch behind the base is rebased: $out"
  record=$(git -C "$p" show "$branch:openspec/changes/archive/2026-01-01-fix-a-rebased-branch/evidence/gate-evidence-stale.md" 2>&1) \
    || fail "the rebase wrote no record on the branch: $record"
  assert_contains "$record" "TEST-demo.xml" "the record names the evidence the rebase invalidated"
  assert_eq "archived-not-green" "$(run_worktree "$p" branch-state 24 "$branch" 2>/dev/null | cut -f1)" \
    "the landing does not read the old green verdict"
  git -C "$w" checkout -q "$red" >/dev/null 2>&1 || fail "the red branch could not be checked out for the rebase"
  out=$(run_worktree "$p" rebase-onto 25 "$red" main 2>&1)
  assert_eq "0" "$?" "the red branch is rebased onto the moved base: $out"
  record=$(git -C "$p" show "$red:openspec/changes/archive/2026-01-02-fix-a-red-branch/evidence/gate-evidence-stale.md" 2>&1) \
    || fail "the rebase wrote no record for the red branch: $record"
  assert_contains "$record" "gate-red.log" "the record names the red gate evidence it invalidated"
  assert_eq "archived-not-green" "$(run_worktree "$p" branch-state 25 "$red" 2>/dev/null | cut -f1)" \
    "the landing does not read the old red verdict either"
}

# The boundary re-reads the tracker (issue #1486). The pre-screen is the only thing that knows which items are
# eligible, and a run used to pay it once: the queue it wrote in its first minute was the queue it worked for its whole
# length. On 2026-12-18 a run started at 13:22 kept that queue, and the six items a person labelled eligible at 12:2x,
# two answers written at 14:0x and one item filed at 13:44 all waited for the next run.
#
# The case holds two eligible items so the queue is **not** empty at the first boundary: the pass the run used to make
# only on an empty queue cannot see the new item, and a run that never re-reads works #22 while the person's pinned
# #77 waits. The item is appended by the first item's own worker, which is the only moment between the two readings.
case_run_anItemAnsweredMidRunIsWorkedByTheSameRun() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prescreen.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/poll.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f
  d=$(scratch); p=$(new_project)
  # The setup `run_one_item` makes, because this case asks for two items and that helper writes `--items 1`: the
  # fixture is copied (the shared directory is never written), a bare remote stands beside it, and the stub forge
  # merges the request the run opens.
  mkdir -p "$d/fixture"
  cp -r "$(scenario one)"/. "$d/fixture"/
  : > "$d/fixture/forge-merge"
  # A second eligible item, so the queue keeps a head at the first boundary.
  jq -c '. as $all | ($all[0] | .number = 22 | .title = "§22 A second eligible bug") as $two | $all + [$two]' \
    "$d/fixture/issues.json" > "$d/fixture/two.json" && mv "$d/fixture/two.json" "$d/fixture/issues.json"
  export GH_STUB_DIR GH_STUB_REPO GH_STUB_RECORD
  GH_STUB_DIR="$d/fixture"
  GH_STUB_REPO="$p"
  GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  sed "s/^LOOP_PR_MERGE_METHOD=.*/LOOP_PR_MERGE_METHOD='--merge'/" "$LOOP_ENGINE/loop.conf" > "$d/run.conf" \
    2>/dev/null && export LOOP_CONF="$d/run.conf"
  stub_success "$d"
  # The worker that files the item: the first item's worker appends a pinned, eligible #77 to the tracker the run is
  # reading. It does the work the stub's own action does first, because an item whose child commits nothing is a cut
  # and the run retries it rather than moving on (issue #961) — and this case is about the item that follows.
  cat > "$d/worker-action.sh" <<ACTION
#!/usr/bin/env bash
case "\${1:-}" in
  worker-tail*|worker-gate*) exit 0 ;;
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    n=\$(cat "$d/items-worked" 2>/dev/null || printf 0)
    n=\$((n + 1)); printf '%s\n' "\$n" > "$d/items-worked"
    [ "\$n" -eq 1 ] || exit 0
    jq -c '. as \$all | (\$all[0] | .number = 77 | .title = "§77 An item filed while the run was working"
              | .labels = (\$all[0].labels + [{name:"agent/next-up"}])) as \$new | \$all + [\$new]' \\
      "$d/fixture/issues.json" > "$d/fixture/new.json"
    mv "$d/fixture/new.json" "$d/fixture/issues.json"
    ;;
esac
ACTION
  export PI_STUB_ACTION="$d/worker-action.sh"
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "2" "$(jq -r '.items | length' "$f")" "the run worked both items it had budget for"
  assert_eq "1" "$(jq -r '[.items[].issue] | map(select(. == 77)) | length' "$f")" \
    "the item filed mid-run was worked by the same run: $(jq -c '[.items[].issue]' "$f")"
  assert_eq "21" "$(jq -r '.items[0].issue' "$f")" "the item the queue held first was worked first"
}

case_run_aBoundaryWithoutAReadingKeepsItsQueue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prescreen.sh tools/loop/prescreen-arm.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/loop/gate-arm.sh tools/loop/report-arm.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/events.tsv tools/loop/phases.tsv tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local d p origin out status f reason
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base where a person left it"
  export GH_STUB_DIR="$d/forge" GH_STUB_REPO="$p"
  cp -R "$(scenario one)/." "$GH_STUB_DIR/" || fail "could not copy the scenario into the case's own stub dir"
  : > "$GH_STUB_DIR/forge-merge"
  # The start pre-screen reads the tracker; the reading at the item boundary is the one that cannot be taken. A
  # wrapper answers `gh issue list` until the first item's worker has started, and refuses it from then on.
  mkdir -p "$d/bin" || fail "could not make the wrapper directory"
  printf '#!/usr/bin/env bash\nif [ -f "%s/list-fails" ] && [ "$1" = issue ] && [ "$2" = list ]; then\n  printf "the tracker did not answer\\n" >&2\n  exit 1\nfi\nexec "%s" "$@"\n' \
    "$d" "$LOOP_ISSUE_FIXTURES/gh" > "$d/bin/gh" || fail "could not write the gh wrapper"
  chmod +x "$d/bin/gh"
  export PATH="$d/bin:$PATH"
  if [ -z "${LOOP_CONF:-}" ] || [ "$LOOP_CONF" = "$LOOP_ENGINE/loop.conf" ]; then
    sed "s/^LOOP_PR_MERGE_METHOD=.*/LOOP_PR_MERGE_METHOD='--merge'/" "$LOOP_ENGINE/loop.conf" > "$d/run.conf" \
      2>/dev/null && export LOOP_CONF="$d/run.conf"
  fi
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "touch '$d/list-fails'"
  out="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review off >"$out" 2>&1; status=$?
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure: $(cat "$out")"
  f=$(state_file "$p")
  [ -f "$d/list-fails" ] || fail "the first item's worker never started, so the boundary was never reached"
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the first item was worked and recorded before the boundary"
  assert_eq "true" "$(jq -r '.run.prescreen.failed // false' "$f")" \
    "the boundary reading's failure is recorded on the run"
  assert_eq "2" "$(jq -r '.run.prescreen.status // 0' "$f")" "with the exit status the pre-screen ended on"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "pre-screen at the item boundary" "the stop names the reading that failed"
  assert_contains "$reason" "exit 2" "and the status it ended on"
  assert_not_contains "$reason" "queue empty" "not the empty queue the failed reading would have read as no items"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "the queue it held is kept, not replaced"
}

case_run_theStartNamesTheBoundaryThatOfferedIt() {
  # files: tools/loop/state.sh tools/loop/state-common.sh tools/loop/state-item.sh tools/loop/state-queue.sh tools/loop/state-readers.sh tools/loop/state-run.sh tools/pi-child-events.sh tools/tooling.json
  local p out f pass_one pass_one_at pass_two
  p=$(new_project)
  init_state "$p" 2 90
  printf '%s' '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' \
    | run_state "$p" queue >/dev/null || fail "queue pass one failed"
  f=$(state_file "$p")
  pass_one=$(jq -r '.run.prescreen.id // ""' "$f")
  [ -n "$pass_one" ] || fail "the queue write records the pre-screen pass's own identifier: got empty"
  pass_one_at=$(jq -r '.run.prescreen.at // ""' "$f")
  [ -n "$pass_one_at" ] || fail "the queue write records the moment it read: got empty"
  run_state "$p" start 21 --change fix-demo >/dev/null || fail "start failed"
  assert_eq "$pass_one" "$(jq -r '.current.boundary.id // ""' "$f")" \
    "the start records the boundary the item was offered at on .current"
  assert_eq "$pass_one_at" "$(jq -r '.current.boundary.at // ""' "$f")" \
    "with the moment the offering reading read"
  assert_eq "$pass_one" "$(jq -r '.live[] | select(.issue == 21) | .boundary.id // ""' "$f")" \
    "and the item's own live entry carries it"
  # A later reading replaces the queue; the start still names the reading that offered the item.
  printf '%s' '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' \
    | run_state "$p" queue >/dev/null || fail "queue pass two failed"
  pass_two=$(jq -r '.run.prescreen.id // ""' "$f")
  [ "$pass_two" != "$pass_one" ] || fail "the later reading is a boundary of its own"
  out=$(run_state "$p" show) || fail "show failed"
  assert_contains "$out" "$pass_one" "show names the reading that offered the item in flight"
  assert_contains "$out" "$pass_one_at" "show prints the moment that reading offered it"
  assert_not_contains "$out" "$pass_two" "it does not print the later reading that replaced the queue"
}

case_run_aConflictingStandingRequestIsRebasedAtTheBoundary() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prescreen.sh tools/loop/prescreen-arm.sh tools/loop/run.sh tools/loop/state.sh tools/loop/state-queue.sh tools/loop/state-readers.sh tools/loop/state-run.sh tools/loop/state-item.sh tools/loop/state-common.sh tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/loop/gate-arm.sh tools/loop/report-arm.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/events.tsv tools/loop/phases.tsv tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  # A standing request the base moved under reads CONFLICTING at the item boundary. The boundary lists the owner's open
  # requests and offers the conflicting one to `rebase_onto_base`, before the tick reads the in-flight ceiling, so the
  # next boundary finds the branch current; a dry run offers nothing (issue #1497).
  local d p origin out status f record standing before
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base"
  # The standing request's own branch, behind the base the first item's landing will move.
  standing=fix/issue-99-standing
  git -C "$p" checkout -q -b "$standing" main >/dev/null 2>&1 || fail "could not make the standing branch"
  printf 'standing\n' > "$p/standing.txt"
  git -C "$p" add standing.txt >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -qm 'fix: a standing request (#99)' >/dev/null 2>&1 \
    || fail "could not commit the standing request"
  git -C "$p" push -q origin "$standing" >/dev/null 2>&1 || fail "could not push the standing branch"
  git -C "$p" checkout -q main >/dev/null 2>&1 || fail "could not switch back to the base"
  before=$(git -C "$p" rev-parse "$standing")
  # The first item's own request (#41, the number the stub's pr create answers) and the standing #42.
  mkdir -p "$d/fixture"
  cp -R "$(scenario one)/." "$d/fixture/"
  cat > "$d/fixture/prs.json" <<'PRS'
[
  {"number":41,"state":"OPEN","headRefName":"fix/issue-21-demo","baseRefName":"main","mergeable":"MERGEABLE","author":{"login":"Framstag"},"statusCheckRollup":[{"name":"gate","conclusion":"SUCCESS"}]},
  {"number":42,"state":"OPEN","headRefName":"fix/issue-99-standing","baseRefName":"main","mergeable":"CONFLICTING","author":{"login":"Framstag"},"statusCheckRollup":[{"name":"gate","conclusion":"SUCCESS"}]}
]
PRS
  jq -c '. as $all | ($all[0] | .number = 22 | .title = "§22 A second eligible bug") as $two | $all + [$two]' \
    "$d/fixture/issues.json" > "$d/fixture/two.json" && mv "$d/fixture/two.json" "$d/fixture/issues.json"
  export GH_STUB_DIR="$d/fixture" GH_STUB_REPO="$p" GH_STUB_RECORD="$d/gh.log"
  : > "$GH_STUB_RECORD"
  if [ -z "${LOOP_CONF:-}" ] || [ "$LOOP_CONF" = "$LOOP_ENGINE/loop.conf" ]; then
    sed "s/^LOOP_PR_MERGE_METHOD=.*/LOOP_PR_MERGE_METHOD='--merge'/" "$LOOP_ENGINE/loop.conf" > "$d/run.conf" \
      2>/dev/null || fail "could not write the loop configuration"
    export LOOP_CONF="$d/run.conf"
  fi
  stub_success "$d"
  out="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review off --push yes >"$out" 2>&1; status=$?
  f=$(state_file "$p")
  record="$(dirname "$f")/run-events.jsonl"
  assert_eq "0" "$status" "the run ended on its own budget: $(cat "$out")"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "the boundary let the run work the second item: $(cat "$out")"
  assert_eq "rebased" "$(jq -r 'select(.kind == "pr-rebase" and .branch == "fix/issue-99-standing") | .outcome' "$record" | head -1)" \
    "the boundary offered the conflicting standing request to the rebase"
  assert_eq "1" "$(jq -r 'select(.kind == "pr-rebase" and .branch == "fix/issue-99-standing" and .outcome == "rebased") | .outcome' "$record" | wc -l | tr -d ' ')" \
    "the boundary rebased the standing branch once"
  git -C "$p" merge-base --is-ancestor main "$standing" || fail "the standing branch was not rebased onto the base"
  [ "$before" != "$(git -C "$p" rev-parse "$standing")" ] || fail "the standing branch's commit was not rewritten"
}

case_run_aSettledRequestIsNotRebased() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prescreen.sh tools/loop/prescreen-arm.sh tools/loop/run.sh tools/loop/state.sh tools/loop/state-queue.sh tools/loop/state-readers.sh tools/loop/state-run.sh tools/loop/state-item.sh tools/loop/state-common.sh tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/loop/gate-arm.sh tools/loop/report-arm.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/events.tsv tools/loop/phases.tsv tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  # A request the forge still calls CONFLICTING whose branch the base already contains is settled work, not a conflict
  # (#1666): its commits are in the base, so a rebase repairs nothing, the forge goes on answering CONFLICTING and the
  # next boundary offers it again — one such branch was rebased 59 times in a day. The pass sets it aside, says so, and
  # leaves the branch's commit exactly where it was.
  local d p origin out status f record standing before
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base"
  standing=fix/issue-99-standing
  git -C "$p" checkout -q -b "$standing" main >/dev/null 2>&1 || fail "could not make the standing branch"
  printf 'standing\n' > "$p/standing.txt"
  git -C "$p" add standing.txt >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -qm 'fix: a standing request (#99)' >/dev/null 2>&1 \
    || fail "could not commit the standing request"
  git -C "$p" checkout -q main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" -c user.name=t -c user.email=t@t merge -q --ff-only "$standing" >/dev/null 2>&1 \
    || fail "could not take the standing branch into the base"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the moved base"
  git -C "$p" push -q origin "$standing" >/dev/null 2>&1 || fail "could not push the standing branch"
  before=$(git -C "$p" rev-parse "$standing")
  mkdir -p "$d/fixture"
  cp -R "$(scenario one)/." "$d/fixture/"
  cat > "$d/fixture/prs.json" <<'PRS'
[
  {"number":42,"state":"OPEN","headRefName":"fix/issue-99-standing","baseRefName":"main","mergeable":"CONFLICTING","author":{"login":"Framstag"},"statusCheckRollup":[{"name":"gate","conclusion":"SUCCESS"}]}
]
PRS
  jq -c '. as $all | ($all[0] | .number = 22 | .title = "§22 A second eligible bug") as $two | $all + [$two]' \
    "$d/fixture/issues.json" > "$d/fixture/two.json" && mv "$d/fixture/two.json" "$d/fixture/issues.json"
  export GH_STUB_DIR="$d/fixture" GH_STUB_REPO="$p" GH_STUB_RECORD="$d/gh.log"
  : > "$GH_STUB_RECORD"
  if [ -z "${LOOP_CONF:-}" ] || [ "$LOOP_CONF" = "$LOOP_ENGINE/loop.conf" ]; then
    sed "s/^LOOP_PR_MERGE_METHOD=.*/LOOP_PR_MERGE_METHOD='--merge'/" "$LOOP_ENGINE/loop.conf" > "$d/run.conf" \
      2>/dev/null || fail "could not write the loop configuration"
    export LOOP_CONF="$d/run.conf"
  fi
  stub_success "$d"
  out="$d/run.txt"
  run_loop "$p" --items 2 --minutes 60 --review off --push yes >"$out" 2>&1; status=$?
  f=$(state_file "$p")
  record="$(dirname "$f")/run-events.jsonl"
  assert_eq "0" "$status" "the run ended on its own: $(cat "$out")"
  assert_eq "0" "$(jq -r 'select(.kind == "pr-rebase" and .branch == "fix/issue-99-standing") | .outcome' "$record" 2>/dev/null | wc -l | tr -d ' ')" \
    "a branch the base already contains is never offered to the rebase"
  # Either outcome is right and both are "not rebased": the branch is left where it was, or the sweep prunes it
  # because its patches are already in the base. What may not happen is the branch being rewritten to publish nothing.
  after=$(git -C "$p" rev-parse --verify --quiet "$standing" || true)
  [ -z "$after" ] || [ "$after" = "$before" ] || fail "the settled branch's commit was rewritten: before=$before after=$after"
}

# A live change is committed with the item that planned it (issue #1455): the change the run copies into the item's
# worktree is added by the end-item commit, the copy's `.openspec.yaml` names the item where the field was absent, and
# the source copy in the project tree is removed after that commit and named in the run's record.
case_run_aCreatedChangeIsCommittedWithTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/events.tsv tools/loop/lib.sh tools/loop/loop.conf tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p w out base_head first events
  p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  # The change names no issue yet: `x-issue:` is the copy-in arm's to write from the number the item already has.
  printf 'schema: spec-driven\ncreated: 2026-01-01\n' > "$p/openspec/changes/add-prepared-change/.openspec.yaml"
  init_state "$p" 31 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change) ||
    fail "start-item refused the prepared change: $out"
  base_head=$(git -C "$w" rev-parse HEAD) || fail "the worktree carries no HEAD"
  run_worktree "$p" end-item 31 a-prepared-change >/dev/null 2>&1 ||
    fail "end-item refused a branch that carries its change"
  first=$(git -C "$w" rev-list --reverse "$base_head"..HEAD | head -1)
  [ -n "$first" ] || fail "the item's branch carries no commit of its own"
  assert_contains "$(git -C "$w" ls-tree -r --name-only "$first")" \
    "openspec/changes/add-prepared-change/proposal.md" "the item's first commit carries the change"
  assert_eq "x-issue: 31" \
    "$(git -C "$w" show "$first:openspec/changes/add-prepared-change/.openspec.yaml" | sed -n '/^x-issue:/p')" \
    "and the change names the item's number"
  [ ! -e "$p/openspec/changes/add-prepared-change" ] ||
    fail "the source copy the item's first commit carries still stands in the project tree"
  events=$(state_file "$p"); events="${events%.json}-events.jsonl"
  assert_contains "$(cat "$events")" '"kind":"change-source-removed"' \
    "the deletion is named in the run's record"
  assert_contains "$(cat "$events")" '"source":"openspec/changes/add-prepared-change"' \
    "and the record names the source copy that went"
}

case_run_theRestoreReadsTheProjectTreeNotThePatch() {
  # files: tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/evidence.sh tools/tooling.json
  # The restore's paths come from the project tree's own reading (issue #1495): a path only the kept patch names is
  # the worktree's diff against the base and is not evidence of a write in the project tree. The probe hands
  # `restore_project_difference` a patch naming `ops.txt` while the two readings differ on `round-wrote.txt` instead,
  # and asserts the restore names back the reading's path alone and leaves the worktree's path where it stands.
  local d p patch report out status
  d=$(scratch); p=$(new_project)
  printf 'base\n' > "$p/ops.txt"
  printf 'base\n' > "$p/round-wrote.txt"
  git -C "$p" add ops.txt round-wrote.txt >/dev/null 2>&1
  git -C "$p" commit -qm 'fixture: the two paths the restore must tell apart' >/dev/null 2>&1 ||
    fail "could not commit the fixture's paths"
  patch="$d/kept.patch"
  printf '%s\n' \
    'diff --git a/ops.txt b/ops.txt' \
    '--- a/ops.txt' \
    '+++ b/ops.txt' \
    '@@ -1 +1 @@' \
    '-base' \
    "+the worktree's line" > "$patch"
  report="$d/probe-report.md"; : > "$report"
  out=$(bash -c '
    root="$1"; patch="$2"; report="$3"
    here="$LOOP_ENGINE"
    LOOP_ROOT="$root"; LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
    source "$here/leftovers.sh"
    before=$(printf "work-tree=true\n")
    after=$(printf "work-tree=true\n M round-wrote.txt\n")
    restore_project_difference "$report" "$before" "$after" "$patch" || true
  ' probe "$p" "$patch" "$report" 2>&1); status=$?
  assert_eq 0 "$status" "the restore probe runs: $out"
  assert_eq "LOOP-OUTSIDE-WRITE-RESTORED: round-wrote.txt" \
    "$(grep '^LOOP-OUTSIDE-WRITE-RESTORED:' "$report" || true)" \
    "the restore names back the project reading's path alone, not the worktree patch's path"
  assert_eq "base" "$(cat "$p/round-wrote.txt")" \
    "the project reading's path is taken back"
  assert_not_contains "$(cat "$report")" "LOOP-OUTSIDE-WRITE-RESTORED:.*ops.txt" \
    "a path only the kept patch names is not named as restored in the project tree"
}

case_run_anIgnoredPathTheRoundDidNotWriteStands() {
  # files: tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/evidence.sh tools/tooling.json
  # A gitignored path the round did not write is the operator's (issue #1496): the project tree's readings never
  # carry an ignored path, so one the restore is handed is not a write the round made — the round's own gitignored
  # write is carried by its kept patch (#1099) — and the untracked arm's `clean`/`rm` pair must leave it standing.
  # The probe hands `restore_project_difference` the two readings alone, the after reading naming the ignored path.
  local d p report out status
  d=$(scratch); p=$(new_project)
  printf 'ignored/\n' >> "$p/.gitignore"
  git -C "$p" commit -qam 'fixture: the operator path is gitignored' >/dev/null 2>&1 ||
    fail "could not commit the fixture's ignore rule"
  mkdir -p "$p/ignored"
  printf 'the operator own file\n' > "$p/ignored/ops.txt"
  git -C "$p" check-ignore -q ignored/ops.txt || fail "the fixture's path is not gitignored"
  report="$d/probe-report.md"; : > "$report"
  cat > "$d/probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; report="$3"
source "$here/lib.sh" 2>/dev/null || true
source "$here/evidence.sh" 2>/dev/null || true
source "$here/leftovers.sh"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
before=$(printf 'work-tree=true\n')
after=$(printf 'work-tree=true\n?? ignored/ops.txt\n')
restore_project_difference "$report" "$before" "$after" || true
EOS
  out=$(bash "$d/probe.sh" "$LOOP_ENGINE" "$p" "$report" 2>&1); status=$?
  assert_eq 0 "$status" "the restore probe runs: $out"
  assert_eq "the operator own file" "$(cat "$p/ignored/ops.txt" 2>/dev/null || true)" \
    "a gitignored path the round did not write is left standing"
  assert_not_contains "$(cat "$report")" "ignored/ops.txt" "and is not named as put back"
}

case_run_theBaseAheadOfItsRemoteIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason sha
  d=$(scratch); p=$(new_project)
  stub_success "$d"
  # A landing on the base branch the remote never received: the tree carries a commit origin/main does not, which
  # is the state a later reset or tidy-up silently drops while the tracker still cites it as landed.
  printf 'the unpublished landing\n' > "$p/landing.txt"
  git -C "$p" add landing.txt >/dev/null 2>&1
  git -C "$p" commit -qm 'fix: the unpublished landing (#1463)' >/dev/null 2>&1 || fail "could not commit the unpublished landing"
  sha=$(git -C "$p" rev-parse --short HEAD)

  # Direct, not `run_loop`: the harness's `publish_base` would push the landing to the remote before the run reads it.
  core_ensure
  out=$( ( cd "$p" && bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 ) 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "5" "$status" "a run whose base is ahead of its remote's base branch is refused"
  assert_contains "$out" "$sha" "the refusal prints the commit the remote lacks"
  assert_contains "$out" "the unpublished landing" "and its subject, so a person sees which landing it is"
  assert_contains "$out" "git push origin main" "and the one command that publishes it, as a command"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "ahead of origin/main" "the reason records the remote branch the base is ahead of"
  assert_contains "$reason" "git push origin main" "and records the command that repairs it"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "the pre-screen was not paid for"
  assert_eq "0" "$(jq -r '.items | length' "$f")" "and no item was started"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  return 0
}

# The copy an item's start places in its worktree is the run's own artifact, not dirt (issue #1532): after the ignore
# rule for the live change family went (issue #1455), the untracked copy read as dirt in `start-item`'s dirty-tree
# guard, so a start refused the worktree the run itself had just made. The paths the start copied are expected; every
# other uncommitted path is still dirt and the refusal names only that path.
case_run_theItemsOwnChangeCopyIsNotDirt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change) ||
    fail "the start refused the prepared change: $out"
  [ -d "$w/openspec/changes/add-prepared-change" ] ||
    fail "the start did not copy the named change into the worktree"
  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change 2>&1) ||
    fail "the start refused the tree the run itself made: $out"
  printf 'wip\n' > "$w/wip.txt"
  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change 2>&1); status=$?
  assert_eq "5" "$status" "dirt beside the copy still refuses the start"
  assert_contains "$out" "wip.txt" "the refusal names the path that is dirt"
  assert_not_contains "$out" "openspec/changes/add-prepared-change" "the refusal names none of the copied change"
}
case_run_aBoundEndedChildWithCommitsEndsDone() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # A child the run ended at its own bound whose branch carries commits, on work the gate passes with no `BLOCKING:`
  # finding, is the item's delivery (issue #1597): the work is finished and only the phase that would have reported it
  # did not. 18 of 41 items ended `cut` on that shape, and a cut keeps the branch **and** the item, so the backlog never
  # drained. The item ends `done`/`closed` with its branch published and `--landing-state request-open --landing-request
  # 41` written, and the run's own end then answers that recorded request again (issue #1507, `run.sh:432`) — the two
  # moments are asserted in order below; a gate that failed on the same shape still cuts.
  local d p conf fifo fixture action pid i status out state log gate origin branch
  d=$(scratch); p=$(new_project)
  origin=$(git -C "$p" remote get-url origin 2>/dev/null) || origin=""
  [ -n "$origin" ] || fail "the throwaway project carries no remote to publish a branch to"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small worker turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" ||
    fail "this case could not shorten the worker's turn bound in loop.conf"
  # The run's gate on the work the cut keeps, as the profile names it: it records the tree it was started in and the
  # commit that tree carries, so the case can tell a gate that ran on the child's own work from one that never ran.
  # Its exit status is the whole of what decides the item below.
  gate="$d/kept-gate.sh"
  cat > "$gate" <<'GATE'
#!/usr/bin/env bash
{ printf 'kept-gate cwd=%s\n' "$PWD"; git log --oneline -5; git status --porcelain -uall; ls demo-half.txt 2>/dev/null; } > "$BOUND_COMMIT_GATE_MARK"
exit "${BOUND_COMMIT_GATE_STATUS:-0}"
GATE
  chmod +x "$gate" || fail "this case could not write the gate stub"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
  stub_success "$d"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  # The child the run ends: it commits the change it archived — the branch the rule is about — and leaves the half it
  # was writing uncommitted, because the kept patch is what the run's own gate measures (`gate_the_kept_work` runs on
  # that patch, and a clean tree would leave nothing to pass).
  action="$d/commit-child.sh"
  cat > "$action" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the fix\n' > demo-fix.txt
    git add -A >/dev/null 2>&1
    git commit -qm 'loop: fix/issue-21-the-demo (#21)' >/dev/null 2>&1
    printf 'and this half is still being written\n' > demo-half.txt
    ;;
esac
ev="${LOOP_CHILD_EVENTS:-}"
[ -n "$ev" ] || exit 1
cat "${CASE_TURNS_FIXTURE:?}" >> "$ev"
EOF
  export PI_STUB_ACTION="$action" CASE_TURNS_FIXTURE="$fixture"
  export BOUND_COMMIT_GATE_MARK="$d/kept-gate-mark.txt"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 90 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  log=$(cat "$GH_STUB_RECORD")

  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $out"
  [ -f "$BOUND_COMMIT_GATE_MARK" ] || fail "the run gated nothing on the work its child committed: $out"
  assert_contains "$(cat "$BOUND_COMMIT_GATE_MARK")" "fix/issue-21-the-demo" \
    "the gate ran on the tree the bound-ended child left, the commit it made included"
  assert_contains "$(cat "$BOUND_COMMIT_GATE_MARK")" "demo-half.txt" \
    "and on the work that tree still carried uncommitted, which is what the gate is given"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "a bound-ended child whose branch carries commits on work the gate passed is the item's delivery, not its loss: $out"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$state")" "so the item ends closed, as any finished work does"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "and carries no stop class: 'bound' is the class a cut carries, and this item was delivered"
  assert_eq "passed" "$(jq -r '.items[0].cutGate.result // ""' "$state")" \
    "the gate that decided it is recorded beside the item, where the boundary and the report read it"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the item ends with that work as its delivery" \
    "and the note says which shape it covered"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_WORKER" \
    "naming the bound that ended the attempt, from the child's own line"
  assert_contains "$(jq -r '.items[0].note' "$state")" "its work is kept at" \
    "and the patch the run kept beside it"
  # The publication is the closed ending's own, and the two moments it leaves are read **in order** (issues #1597,
  # #1507). First the run publishes the branch and writes the record `--landing-state request-open
  # --landing-request 41`: at that moment the landing is the boundary's to take and the run has asked the forge
  # nothing — the line the run prints as it writes that record says the request stands, and no landing is recorded
  # on the item yet. Then the run's own end answers that recorded request again (`resume_request_open_landings`,
  # `run.sh:432`): the forge takes it, so the record ends `pr-merged` with the closure the resume made.
  branch=$(sed -n 's/^gh pr create --head \([^ ]*\) .*/\1/p' "$GH_STUB_RECORD" | head -1)
  [ -n "$branch" ] || fail "the item published no branch through a request: $out"
  assert_contains "$log" "pr create --head $branch" "a standing request was opened on the item's branch"
  # The first moment: the run's own line for the record it just wrote, handing that landing to the boundary.
  assert_contains "$out" "is done: the child the run ended left $branch" \
    "the record hands the landing to the boundary rather than to the next child, and the run says so on its own line"
  assert_contains "$out" "request #41 stands for it" "and names the request it recorded open"
  # The second moment, and the order between them: the run's end answers the record it wrote earlier, so the line
  # for the resumed landing stands after the delivery line in the run's own stream.
  delivered_line=$(printf '%s\n' "$out" | grep -n 'is done: the child the run ended left' | head -1 | cut -d: -f1)
  resumed_line=$(printf '%s\n' "$out" | grep -n 'by the resumed close arm' | head -1 | cut -d: -f1)
  [ -n "$delivered_line" ] || fail "the run's stream never carried the delivery line: $out"
  [ -n "$resumed_line" ] || fail "the run's end never answered the recorded request: $out"
  [ "$delivered_line" -lt "$resumed_line" ] ||
    fail "the request was answered before the record was written, so the record never handed the landing to the boundary (delivery line $delivered_line, resumed landing $resumed_line)"
  assert_eq "pr-merged" "$(jq -r '.items[0].landed.state // ""' "$state")" \
    "the run's own end answered the recorded request and the forge took it"
  assert_eq "41" "$(jq -r '.items[0].landed.request // ""' "$state")" "with the request's own number"
  assert_eq "$branch" "$(jq -r '.items[0].landed.branch // ""' "$state")" \
    "and about the branch the item published, never the forge's own head reading of some other request"
  assert_contains "$(jq -r '.items[0].merged.evidence // ""' "$state")" "by the resumed close arm" \
    "the landing names the arm that took it"
  assert_eq "" "$(git -C "$origin" rev-parse --verify --quiet "refs/heads/$branch" 2>/dev/null || true)" \
    "and the resumed landing released the branch it landed, the way any landing does"
  assert_eq "1" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" \
    "and the one closure is the resume's own, not the run's close phase"
  assert_eq "0" "$(grep -c 'too-wide' "$GH_STUB_RECORD" || true)" \
    "and no shaping hold is written over work whose branch carries the change: the ground that finding states is a tree still at the base"

  # …and the same shape with the gate failing keeps the cut: the result is what decides, not the commits.
  local d2 p2 out2 state2 log2
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d2/loop.conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the second project's turn bound"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
  stub_success "$d2"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d2/events.jsonl"
  export PI_STUB_ACTION="$action" CASE_TURNS_FIXTURE="$d2/events.jsonl"
  export BOUND_COMMIT_GATE_MARK="$d2/kept-gate-mark.txt" BOUND_COMMIT_GATE_STATUS=1
  fifo="$d2/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p2" --items 1 --minutes 90 --review off > "$d2/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child of the second project never started"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the second run was still waiting after 90 s on a child past its recorded bound"
  fi
  wait "$pid"; exec 8>&-
  out2=$(cat "$d2/out")
  state2=$(state_file "$p2")
  log2=$(cat "$GH_STUB_RECORD")
  assert_eq "cut" "$(jq -r '.items[0].result' "$state2")" \
    "a gate that failed on the same shape keeps the cut the bound leaves: $out2"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state2")" "with the bound as its stop class"
  assert_eq "failed" "$(jq -r '.items[0].cutGate.result // ""' "$state2")" "and the gate's own result recorded beside it"
  assert_eq "0" "$(grep -c 'pr create' <<<"$log2" || true)" "no request is opened over a tree whose measurement failed"
  return 0
}

# A live change that lost its files is named by the run's pre-screen arm (issue #1530): a directory under the change
# family holding its `.openspec.yaml` and no other file is a change whose artifacts are gone, so the arm reports
# `change-empty=<path>` and exits non-zero instead of letting the run continue and say ok.
case_run_aChangeEmptiedUnderTheRunIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/prescreen-arm.sh tools/loop/prescreen.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason control ctl_out ctl_status fake
  d=$(scratch); p=$(new_project)
  mkdir -p "$p/openspec/changes/a-change-emptied-under-the-run" ||
    fail "could not create the emptied change directory"
  printf 'schema: spec-driven\ncreated: 2026-01-01\nx-issue: none\n' \
    > "$p/openspec/changes/a-change-emptied-under-the-run/.openspec.yaml"
  init_state "$p" 3 90
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "a run whose live change lost its files is refused by its pre-screen arm"
  assert_contains "$out" "change-empty=openspec/changes/a-change-emptied-under-the-run" \
    "the arm names the emptied change directory"
  f=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "exit 5" "the run records the arm's exit status"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started for the emptied set"
  # the control: a live change carrying one artifact beside its metadata is an ordinary change, named by nothing
  control=$(new_project)
  mkdir -p "$control/openspec/changes/a-live-change-holding-its-files"
  printf 'schema: spec-driven\ncreated: 2026-01-01\nx-issue: none\n' \
    > "$control/openspec/changes/a-live-change-holding-its-files/.openspec.yaml"
  printf '# Proposal — the live change\n' \
    > "$control/openspec/changes/a-live-change-holding-its-files/proposal.md"
  init_state "$control" 3 90
  ctl_out=$(bash -c '
    root="$1"; engine="$2"; log="$3"
    here="$engine"
    LOOP_ROOT="$root"
    LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
    LOOP_RUN_EVENTS="$root/.pi/issue-loop/events.jsonl"
    dry_run=0
    source "$engine/prescreen-arm.sh"
    pre_screen "$log"
  ' probe "$control" "$LOOP_ENGINE" "$d/control.log" 2>&1); ctl_status=$?
  if [ "$ctl_status" = "5" ]; then
    fail "a live change still holding its files was refused by the pre-screen arm: $ctl_out"
  fi
  assert_not_contains "$ctl_out" "change-empty=" "and the arm names no empty change"
}

case_run_aMergeableRequestBehindTheBaseIsBroughtUpToDate() {
  # files: tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/evidence.sh tools/loop/state.sh
  # A request the forge calls MERGEABLE but whose branch does not contain the base is red for a tree it predates, and
  # nothing moves its base (issue #1703): the landing waits for CLEAN, the rebase pass offered only CONFLICTING, so
  # the request stands for ever. Measured 2026-12-25: #1437 #1528 #1692 #1706 #1709 all stood this way, and four of
  # them went green only when a person merged main into the branch.
  local d p out
  d=$(scratch); p=$(new_project)
  # `new_project` already gives the fixture an origin and a pushed main; the request's branch is cut from main and
  # left behind by a commit main takes afterwards.
  git -C "$p" checkout -q -b fix/issue-21-behind main >/dev/null 2>&1 || fail "could not cut the request's branch"
  printf 'the request\n' > "$p/request.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: issue-21 the request" >/dev/null 2>&1 ||
    fail "could not commit the request"
  git -C "$p" push -q origin fix/issue-21-behind >/dev/null 2>&1 || fail "could not publish the request"
  git -C "$p" checkout -q main >/dev/null 2>&1 || fail "could not return to the base"
  printf 'the base moved on\n' > "$p/base.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "the base moved on" >/dev/null 2>&1 ||
    fail "could not move the base"
  git -C "$p" push -q origin main >/dev/null 2>&1 || true
  init_state "$p" 1 90
  # `rebase-onto` works on the run's kept worktree, so the fixture needs one: without it the pass has nowhere to
  # rebase and every request reads `current`.
  git -C "$p" worktree add -q --detach "$d/wt" main >/dev/null 2>&1 || fail "could not make the kept worktree"
  cat > "$d/probe.sh" <<'EOS'
set -u
here="$1"; root="$2"; wt="$3"
source "$here/lib.sh" 2>/dev/null || true
source "$here/evidence.sh" 2>/dev/null || true
source "$here/leftovers.sh"
LOOP_ROOT="$root"; LOOP_PROJECT_ROOT="$root"; LOOP_DIR="$here"
LOOP_WORKTREE="$wt"; export LOOP_WORKTREE
LOOP_STATE_FILE="$root/.pi/issue-loop/run.json"
may_close=yes
gh() {
  case "$*" in
    "api user --jq .login") printf 'Framstag\n' ;;
    "pr list --limit 100 --json number,mergeable,headRefName,baseRefName,author")
      printf '%s\n' '[{"number":41,"mergeable":"MERGEABLE","headRefName":"fix/issue-21-behind","baseRefName":"main","author":{"login":"Framstag"}}]' ;;
    *) return 1 ;;
  esac
}
loop_emit() { printf 'emit %s\n' "$*"; }
loop_note() { printf 'note %s\n' "$*"; }
rebase_conflicting_requests
EOS
  out=$(bash "$d/probe.sh" "$LOOP_PROJECT_ROOT/tools/loop" "$p" "$d/wt" 2>&1)
  assert_contains "$out" "pr-rebase issue=21 branch=fix/issue-21-behind" "the mergeable request behind the base is offered: $out"
  assert_contains "$out" "outcome=rebased" "and the repair is a rebase, the same road the conflicting one takes"
  git -C "$p" merge-base --is-ancestor main fix/issue-21-behind ||
    fail "the branch does not contain the base after the pass: $out"
  git -C "$p" fetch -q origin >/dev/null 2>&1 || true
  assert_eq "$(git -C "$p" rev-parse fix/issue-21-behind)" \
    "$(git -C "$p" rev-parse refs/remotes/origin/fix/issue-21-behind 2>/dev/null || printf '?')" \
    "and the rewritten branch was published, or the forge keeps reading the old head"
}
case_run_aChildTheRunEndedLeavesItsTreeCommitted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out branch base trailer
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The run writes labels through the stub tracker, and a stub without a record file refuses the write (the same
  # seam every case that lets a run reach its first child opens).
  export GH_STUB_RECORD="$d/gh.log"; : > "$d/gh.log"
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  # The child writes the change into the worktree and then never answers: the state four rounds in twelve hours
  # reached, where the whole change was written and the report was not (issue #1323, first half #1345).
  cat > "$d/action.sh" <<'ACTION'
cd "${LOOP_WORKTREE:-$PWD}" || exit 1
printf 'the change\n' > demo-fix.txt
mkdir -p openspec/changes/fix-demo
printf '# demo\n' > openspec/changes/fix-demo/proposal.md
ACTION
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo" PI_STUB_ACTION="$d/action.sh"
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
    fail "the run was still waiting after 60 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  # The result is not a delivery: the gate still decides and nothing is closed on the item.
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still cut, not blocked"
  # …and the tree is a commit: the whole point of the change. The branch is the item's own, and its tip carries the
  # run's message with the trailer that says this commit is the run's record of the tree and not the child's answer.
  branch=$(git -C "$p" branch --list 'fix/issue-21*' --format='%(refname:short)' | head -1)
  [ -n "$branch" ] || fail "the item's branch is gone, so nothing could have been committed: $out"
  base=$(jq -r '.items[0].base // "main"' "$(state_file "$p")" 2>/dev/null)
  case "$base" in ''|null) base=main ;; esac
  [ "$(git -C "$p" rev-parse "$branch")" != "$(git -C "$p" rev-parse "$base")" ] \
    || fail "the tree was left at the base: the change the child wrote is not committed"
  trailer=$(git -C "$p" log -1 --format='%B' "$branch")
  assert_contains "$trailer" "Loop-Interrupted:" "the commit says it is the run's record of an ended child"
  assert_contains "$trailer" "#21" "and it names the item it belongs to"
  assert_eq "demo-fix.txt" "$(git -C "$p" diff --name-only "$base" "$branch" | head -1)" \
    "the file the child wrote is in the commit"
  assert_contains "$out" "end-item skipped — the run ended this child" "the run still says end-item was not asked"
  assert_contains "$out" "the tree was committed as" "and it says what it committed instead"
}
