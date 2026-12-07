#!/usr/bin/env bash
# The cases of group `run`, chunk 8 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#aChainOfZeroContinuationsEndsAtTheCheckpoint'
  printf '%s\n' 'run#aWorkerBelowItsCheckpointIsNotSplit'
  printf '%s\n' 'run#aWorkerAtTheCheckpointWithNoWorkRunsOn'
  printf '%s\n' 'run#aCutWhosePatchDoesNotApplyIsLeftCut'
  printf '%s\n' 'run#aCutRunsItsGateOnTheKeptWork'
  printf '%s\n' 'run#aRunEndedDuringItsCutGateEndsItAndRecordsTheBound'
  printf '%s\n' 'run#theRecordedZeroKeepsTheContextBoundOff'
  printf '%s\n' 'run#aQuotaHoldPausesTheRunAndResumesIt'
  printf '%s\n' 'run#theQuotaSwitchIsExplicit'
  printf '%s\n' 'run#anUndeclaredKindStopsTheRun'
  printf '%s\n' 'run#aDeclaredKindMissingAFieldStopsTheRun'
  printf '%s\n' 'run#aFullRecordRotatesAndSaysSo'
  printf '%s\n' 'run#theRotationKeepsTheOlderFile'
  printf '%s\n' 'run#theBoundIsARecordedValue'
  printf '%s\n' 'run#anEventNamesAnIssueAndAPhaseNeverAPosition'
  printf '%s\n' 'run#aFactPrintedOnceIsRecordedOnce'
  printf '%s\n' 'run#aConvertedSiteRendersFromItsRecord'
  printf '%s\n' 'run#aFreeTextReasonSurvivesTheRoundTrip'
  printf '%s\n' 'run#aGreenCutIsTheItemsDelivery'
  printf '%s\n' 'run#aBoundEndedChildOnItsOwnDeliveryIsNotACut'
  printf '%s\n' 'run#aDivergentRouteIsPrintedBesideTheVerdict'
  printf '%s
' 'run#theRunsOwnResidueIsQuarantinedAndTheStartGoesOn'
  printf '%s\n' 'run#resetWorktreeRestoresTheWriteBitItNeeds'
  printf '%s\n' 'run#theWorkerArmIsTheChildsOwnBody'
  printf '%s\n' 'run#theContinuationArmIsTheChildsOwnBody'
  printf '%s\n' 'run#aRoundThatAnsweredNothingTwiceLeavesACleanTree'
}

case_run_aChainOfZeroContinuationsEndsAtTheCheckpoint() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_ITEM_CONTINUATIONS_MAX=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\nLOOP_ITEM_CONTINUATIONS_MAX=0\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTINUATIONS_MAX=0' "$conf" || fail "this case could not record a chain of no continuations"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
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
    printf 'a continuation this run was not allowed to start\n' >> "$d/continuation-ran.txt"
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
  # The child is held until the case has seen the checkpoint on the run's own output: the split is what this case is
  # about, and a run that never reaches it would otherwise pass by ending the child on its wall clock.
  for i in $(seq 1 600); do
    grep -q '^LOOP-CONTEXT:' "$d/out" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a run whose chain may not be continued still ends cleanly: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint is still named on the run's own output"
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' "$PI_STUB_LOG" 2>/dev/null || true)" \
    "no continuation child is started when the recorded chain allows none: $out"
  [ ! -f "$d/continuation-ran.txt" ] || fail "the continuation child ran although the chain allows none"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and no continuation step is recorded"
  assert_contains "$(jq -r '.items[0].note' "$f")" "reached the recorded context checkpoint" \
    "the item's note names the checkpoint the run reached, and then stopped continuing it"
  return 0
}
case_run_aWorkerBelowItsCheckpointIsNotSplit() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: the worker answered below the checkpoint, and what the tree owes is a diagnosis
LOOP-RED-TEST: none — nothing was changed' 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  # 60 000 is below the recorded checkpoint, and the child is held for three seconds rather than answering at once,
  # so the run takes its whole-second reading and has the 60 000 in hand while the child still runs — a split at any
  # reading would end it here.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":60000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md)
    cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}"
    sleep 3
    ;;
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1
  status=$?
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run whose worker stayed below the checkpoint is not a failed run: $out"
  assert_not_contains "$out" "LOOP-CONTEXT:" "no checkpoint line is printed below the recorded 90000"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker that ended by itself"
  assert_not_contains "$(cat "$report")" "LOOP-TIMEOUT" "the child below the checkpoint is ended by nothing but its own answer"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "no continuation child is started for a worker that never reached the checkpoint"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the state carries no checkpoint continuation"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item keeps the worker's own answer: $out"
  return 0
}
case_run_aWorkerAtTheCheckpointWithNoWorkRunsOn() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: the worker read the item and wrote nothing, and what the tree owes is a diagnosis
LOOP-RED-TEST: none — nothing was changed' 'VERDICT: PASS'
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_WARN=90000' "$conf" || fail "this case could not record the checkpoint in loop.conf"
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md) cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}" ;;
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
  for i in $(seq 1 200); do
    grep -q 'LOOP-CONTEXT:' "$d/out" 2>/dev/null && break
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run whose worker left nothing at the checkpoint is not a failed run: $out"
  assert_contains "$out" "LOOP-CONTEXT:" "the checkpoint was read while the child ran, so the split was a decision and not a missed reading"
  assert_eq "1" "$(grep -c '^LOOP-CONTEXT:' <<<"$out" || true)" "and named once"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the worker that reached the checkpoint with nothing to continue"
  assert_not_contains "$(cat "$report")" "LOOP-TIMEOUT" \
    "a child with nothing to continue is not ended at the checkpoint, so the recorded stop below it still stands"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "no continuation child is started from an empty patch"
  f=$(state_file "$p")
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "and the state carries no checkpoint continuation"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$f")" \
    "the item keeps the worker's own answer rather than a cut at the checkpoint: $out"
  return 0
}
case_run_aCutWhosePatchDoesNotApplyIsLeftCut() {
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
  # The worker crosses the bound without writing anything: what `keep_leftovers` writes is the patch's preamble and no
  # hunk, which neither `git apply` nor `--3way` takes (measured on items/16, exit 128, "no valid patches in input").
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
JSON
  action="$d/child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
case "\$1" in
  worker-prompt.md) cat "$fixture" >> "\${LOOP_CHILD_EVENTS:-}" ;;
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
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child whose context had passed the recorded bound"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a cut whose kept work does not apply is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "no continuation is started from a patch the applier does not take: $out"
  f=$(state_file "$p")
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item stays cut, which is the phase the next run resumes"
  assert_eq "no-apply" "$(jq -r '.resumes["21"].outcome // ""' "$f")" \
    "and the applier's answer is recorded, not swallowed"
  assert_contains "$(jq -r '.items[0].note' "$f")" "does not apply onto the branch's HEAD" \
    "the item's note says why it was not continued"
  assert_eq "null" "$(jq -r '.items[0].cutGate // "null"' "$f")" \
    "a patch that carries no file leaves no tree to measure, so the run records no gate result for it (issue #885)"
  assert_contains "$out" "the work its ended worker left does not apply onto the branch's HEAD" \
    "and so does the run's own output, so a reader of the console is not left with a silent cut"
  return 0
}
case_run_aCutRunsItsGateOnTheKeptWork() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out f log gate
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  conf="$d/loop.conf"
  # The continuation is ended at the **turn** bound and not at the ceiling, because the two readings have different
  # consequences since issue #956: a second child the ceiling ended is the item's shape (`too-wide`, no third child),
  # while a bound that measures the phase's progress leaves the item `cut` with the work it kept. This case is about
  # the second, so the turn bound is recorded low and the child reports turns without growing its context.
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_CHILD_TURNS_MAX_WORKER=/d' "$LOOP_CONF" > "$conf" ||
    fail "could not copy loop.conf"
  printf 'LOOP_ITEM_CONTEXT_MAX=200000\nLOOP_ITEM_CONTEXT_WARN=90000\nLOOP_CHILD_TURNS_MAX_WORKER=3\n' >> "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$conf" || fail "this case could not record the context bound in loop.conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not record the turn bound the continuation is ended at"
  # The run's own gate, as the stub the profile names: it records the tree it was started in and the work that tree
  # holds, and it is the only thing in this case that can say the gate was run at all — the item ends `cut` whether it
  # ran or not, which is exactly the shape the change is about.
  gate="$d/cut-gate.sh"
  cat > "$gate" <<'GATE'
#!/usr/bin/env bash
{ printf 'cut-gate cwd=%s\n' "$PWD"; git status --porcelain -uall; } > "$CUT_GATE_MARK"
exit "${CUT_GATE_STATUS:-0}"
GATE
  chmod +x "$gate" || fail "this case could not write the gate stub"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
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
  # The worker crosses the ceiling (the bound that cuts it), and the one continuation is held in the tree and reports
  # turns under the ceiling, so the run ends it on the turn bound (#790) and the item is `cut` with the work it kept —
  # the shape this case reads. Neither child is released by the case.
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
esac
exit 0
EOF
  export PI_STUB_ACTION="$action"
  export CUT_GATE_MARK="$d/cut-gate-mark.txt"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  exec 8<> "$fifo"
  # The case's own margin: two children ended at the bound and one gate started between them, on a host that need not be
  # free (issue #308).
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 90 s on an item whose two children had both crossed the recorded bound"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a cut gated on its kept work is not a failed run: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "the item is continued once — the worker the ceiling cut, and the continuation the turn bound ended: $out"
  assert_eq "2" "$(grep -cE '^prompt: worker-(prompt|prompt-continuation)\.md$' <<<"$log" || true)" \
    "and no third child starts, because the chain stops on the bound that ended its second session"
  [ -f "$CUT_GATE_MARK" ] || fail "the run recorded no gate on the work its cut kept: $out"
  assert_contains "$(cat "$CUT_GATE_MARK")" "demo-fix.txt" \
    "the gate ran on the tree the cut child left, not on the base"
  assert_contains "$(cat "$CUT_GATE_MARK")" "demo-fix-2.txt" \
    "and on the work the continuation added beside it, because that is the tree the item ends on"
  f=$(state_file "$p")
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item is still cut — a gate result is not a verdict"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$f")" "and still names the bound that ended it"
  assert_eq "passed" "$(jq -r '.items[0].cutGate.result // ""' "$f")" \
    "with the gate's result recorded beside the cut, where the next run reads it: $out"
  assert_contains "$(jq -r '.items[0].cutGate.log // ""' "$f")" "cut-gate.log" \
    "and the log that result was read from, inside the item's own directory"
  [ -f "$p/.pi/issue-loop/items/21/cut-gate.log" ] || fail "the gate's log was recorded but not kept beside the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "the gate ran on the work it kept and passed" \
    "the item's note says so, which is the line the caller's resume action carries"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "a cut closes nothing"
  return 0
}
case_run_theRecordedZeroKeepsTheContextBoundOff() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  sed -e '/^LOOP_ITEM_CONTEXT_MAX=/d' -e '/^LOOP_ITEM_CONTEXT_WARN=/d' "$conf" > "$conf.zero" ||
    fail "could not record the context bound off"
  printf 'LOOP_ITEM_CONTEXT_MAX=0\nLOOP_ITEM_CONTEXT_WARN=0\n' >> "$conf.zero"
  mv "$conf.zero" "$conf"
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=0' "$conf" || fail "this case could not record the context bound off in loop.conf"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The same fixture stream the bound-on case appends, written by the child's action so the run can see it while the
  # child still runs: with the bound off it must change nothing about how the child ends.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant"}}
{"type":"message_update","usage":{"input":170000,"output":10,"cacheRead":40000,"cacheWrite":0}}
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
sleep 5
EOF
  export PI_STUB_ACTION="$action"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "item-context-max=0" "the run's header says the context bound is off"
  assert_not_contains "$out" "LOOP-CONTEXT:" "and the checkpoint is off with it"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the wall clock ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "with the bound off, the recorded wall clock is the one that ends the child"
  assert_not_contains "$(cat "$report")" "context bound" "and no context bound is named in its transcript"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded cut, as before"
  return 0
}
case_run_aQuotaHoldPausesTheRunAndResumesIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p out reader
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # `state.sh` is a **child** of the run, and `run.sh` takes `LOOP_CONF` out of every child's environment so a child
  # reads the profile beside its own engine (issue #277) — so what this case hands the engine is not a scratch
  # profile but a project whose own reader holds once. The command comes from the project's configuration rather than
  # from this case: a conf whose reader key names something else is a case that has stopped testing anything, and it
  # fails here instead of passing by never asking. Both shapes the key may have are read — the plain command, and the
  # fill-if-unset expansion that makes the key switchable per run — because the case is about the *command*, not about
  # how the file spells it.
  reader=$(sed -n 's/^LOOP_QUOTA_CMD="\(.*\)"$/\1/p' "$LOOP_CONF" | tail -1)
  case "$reader" in
    *'${'*)
      # ${LOOP_QUOTA_CMD-<command>}: drop the closing brace, then everything up to the operator. The *first* `-` is
      # the operator — the key's own name carries none — so a `:-` is read the same way.
      reader="${reader%\}}"
      reader="${reader#*-}"
      ;;
  esac
  [ "$reader" = "bash tools/loop-quota.sh" ] ||
    fail "this case reads the project's quota reader out of loop.conf, and the key now names '$reader'"
  # The reader is committed rather than left beside the tree: an untracked file makes the project dirty, which the
  # run refuses before its pre-screen (issue #284). The counter it keeps is under the gitignored `.pi/`.
  cat > "$p/tools/loop-quota.sh" <<EOF
#!/usr/bin/env bash
calls=\$(cat "$p/.pi/quota-calls" 2>/dev/null || printf 0)
printf '1\\n' >> "$p/.pi/quota-calls"
if [ "\${calls:-0}" = "0" ]; then
  printf 'quota: the weekly window has 0%% left\\n'
  printf 'resume-at %s\\n' "\$(( \$(date +%s) + 1 ))"
  exit 3
fi
printf 'quota: go\\n'
exit 0
EOF
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "the project's own quota reader" >/dev/null 2>&1 ||
    fail "could not commit the project's quota reader"
  stub_success "$d"
  out=$( run_loop "$p" --items 1 --minutes 90 --review off 2>&1 ) ||
    fail "a paused run is not a failed run"
  assert_contains "$out" "pause: quota: the weekly window has 0% left" "the run pauses with the reader's own reason"
  assert_eq "1" "$(jq -r '.run.holds | length' "$(state_file "$p")")" "the wait is kept in the run's record"
  assert_eq "1" "$(jq -r '.run.holds[0].seconds' "$(state_file "$p")")" "for the second the reader named"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item runs once the window returns"
  assert_contains "$(jq -r '.run.stop.reason' "$(state_file "$p")")" "item cap" "and the run ends on its own cap"
}
case_run_theQuotaSwitchIsExplicit() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/ tools/loop-quota.sh tools/pi-child-events.sh tools/tooling.json
  local d p1 p2 p3 out
  d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # A reader that records that it was asked and then lets the run go, committed into the project: the reader's path
  # is the one the configuration names, so this is the project the engine would ask. Committed, because an untracked
  # file makes the project dirty and the run refuses that before its pre-screen (issue #284).
  reader_stub() { # reader_stub <project>
    local q="$1"
    cat > "$q/tools/loop-quota.sh" <<EOF
#!/usr/bin/env bash
: > "$q/.pi/quota-was-asked"
printf 'quota: go\n'
exit 0
EOF
    git -C "$q" add -A >/dev/null 2>&1
    git -C "$q" commit -qm "the project's own quota reader" >/dev/null 2>&1 ||
      fail "could not commit the project's quota reader"
  }
  # 1. the configuration: armed by default, and the header says so.
  p1=$(new_project); reader_stub "$p1"
  out=$( run_loop "$p1" --items 1 --minutes 90 --review off 2>&1 ) || fail "the run failed"
  assert_contains "$out" "quota=loop-quota.sh" "the header names the reader the configuration armed"
  [ -e "$p1/.pi/quota-was-asked" ] ||
    fail "the configured reader was never asked, so this case would pass on a run that ignores the key"
  # 2. the flag a person holds: `--no-quota`, and nothing is asked at all.
  p2=$(new_project); reader_stub "$p2"
  out=$( run_loop "$p2" --items 1 --minutes 90 --review off --no-quota 2>&1 ) || fail "the run failed"
  assert_contains "$out" "quota=off" "--no-quota turns the reader off for this run"
  [ ! -e "$p2/.pi/quota-was-asked" ] || fail "a reader this run was told to skip was still asked"
  # 3. the environment, for a caller that cannot pass a flag (a scheduler, another script): a **set** value wins over
  #    the file, and set-but-empty is the switch — the reason the key is a fill-if-unset expansion rather than a plain
  #    assignment, which would silently ignore an empty one.
  p3=$(new_project); reader_stub "$p3"
  out=$( ( export LOOP_QUOTA_CMD=""; run_loop "$p3" --items 1 --minutes 90 --review off ) 2>&1 ) || fail "the run failed"
  assert_contains "$out" "quota=off" "a set-but-empty environment value turns the reader off too"
  [ ! -e "$p3/.pi/quota-was-asked" ] || fail "a set-but-empty LOOP_QUOTA_CMD did not turn the reader off"
}
case_run_anUndeclaredKindStopsTheRun() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" no-such-kind issue=7 ) 2>&1 ) || status=$?
  assert_eq "3" "$status" "an undeclared kind stops the run"
  assert_contains "$out" "no-such-kind" "the refusal names the kind: $out"
  [ ! -s "$rec" ] || fail "a refused kind still wrote a line into the record"
}
case_run_aDeclaredKindMissingAFieldStopsTheRun() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" pause reason=quota ) 2>&1 ) || status=$?
  assert_eq "3" "$status" "a declared kind missing a field stops the run"
  assert_contains "$out" "pause" "the refusal names the kind: $out"
  assert_contains "$out" "seconds" "and the field that was not handed: $out"
  [ ! -s "$rec" ] || fail "a refused field still wrote a line into the record"
}
case_run_aFullRecordRotatesAndSaysSo() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=one seconds=1 ) >/dev/null
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=two seconds=2 ) >/dev/null
  [ ! -e "$rec.1" ] || fail "the record rotated before it passed its bound"
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=three seconds=3 ) >/dev/null
  [ -s "$rec.1" ] || fail "the record passed its bound of 50 bytes and was not rotated"
  assert_eq "record-rotated" "$(head -1 "$rec" | jq -r .kind)" \
    "the new file opens with the event that says it is not the run's first fact"
  assert_contains "$(head -1 "$rec")" '"bound":50' "the rotation names the bound it fired at"
}
case_run_theRotationKeepsTheOlderFile() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec kept
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=one seconds=1 ) >/dev/null
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=two seconds=2 ) >/dev/null
  ( cd "$p" && LOOP_RUN_EVENTS_MAX_BYTES=50 bash "$p/.pi/emit.sh" pause reason=three seconds=3 ) >/dev/null
  kept=$(cat "$rec.1")
  assert_contains "$kept" '"reason":"one"' "the file the rotation kept holds the first event"
  assert_contains "$kept" '"reason":"two"' "and the one before the rotation"
  assert_not_contains "$kept" '"reason":"three"' "the event that caused the rotation is in the new file: $kept"
  assert_contains "$(cat "$rec")" '"reason":"three"' "and the new file holds it"
}
case_run_theBoundIsARecordedValue() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv
  local conf default
  conf=$(sed -n 's/^LOOP_RUN_EVENTS_MAX_BYTES=\([0-9][0-9]*\).*/\1/p' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$conf" ] || fail "loop.conf records no LOOP_RUN_EVENTS_MAX_BYTES"
  default=$(sed -n 's/^LOOP_EVENT_DEFAULT_MAX_BYTES=\([0-9][0-9]*\)$/\1/p' "$LOOP_ENGINE/lib.sh" | head -1)
  assert_eq "$conf" "$default" \
    "an unset key falls back to the default the writer names, and that default is the recorded one"
}
case_run_anEventNamesAnIssueAndAPhaseNeverAPosition() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  ( cd "$p" && bash "$p/.pi/emit.sh" progress phase=item elapsed=37s what="item #894 selected" ) >/dev/null
  assert_contains "$(tail -1 "$rec")" '"phase":"item"' "the phase is what the event names"
  ( cd "$p" && bash "$p/.pi/emit.sh" item-result issue=894 result=closed detail=landed wall=42 rounds=1 ) >/dev/null
  assert_contains "$(tail -1 "$rec")" '"issue":894' "and an item fact names the issue, as a number"
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" item-result issue=894 result=closed detail="52.5200,13.4050" wall=42 rounds=1 ) 2>&1 ) || status=$?
  assert_eq "3" "$status" "a value shaped like a position is refused"
  assert_contains "$out" "position" "and the refusal says which rule it broke: $out"
}
case_run_aFactPrintedOnceIsRecordedOnce() {
  # files: tools/loop/lib.sh tools/loop/run.sh tools/loop/events.tsv tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec recorded
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  init_state "$p" 1 90
  out=$(run_loop "$p" --items 0 --minutes 0 --review off --dry-run 2>&1) || fail "the run failed: $out"
  rec="$p/.pi/issue-loop/run-events.jsonl"
  [ -s "$rec" ] || fail "the run printed its header and wrote no record at $rec"
  assert_eq "1" "$(jq -s '[.[] | select(.kind == "run-start")] | length' "$rec")" \
    "the header is one event and not a line per flag"
  assert_contains "$out" "items=0 " "the line a reader greps still carries its flags: $out"
  assert_contains "$out" "record=$rec" "and it names the record it wrote: $out"
  assert_eq "0" "$(jq -r 'select(.kind == "run-start") | .items' "$rec" | head -1)" \
    "the record's items is the number the line printed"
  recorded=$(sed -n 's/^LOOP_RUN_EVENTS_MAX_BYTES=\([0-9][0-9]*\).*/\1/p' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  assert_eq "$recorded" "$(jq -r 'select(.kind == "run-start") | .record_max' "$rec" | head -1)" \
    "and the bound it names is the recorded one"
}
case_run_aConvertedSiteRendersFromItsRecord() {
  # files: tools/loop/lib.sh tools/loop/run.sh tools/loop/events.tsv tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec kind line n compared=0
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  init_state "$p" 1 90
  out=$(run_loop "$p" --items 0 --minutes 0 --review off --dry-run 2>&1) || fail "the run failed: $out"
  rec="$p/.pi/issue-loop/run-events.jsonl"
  [ -s "$rec" ] || fail "the run wrote no record at $rec"
  for kind in $(jq -r '.kind' "$rec" | sort -u); do
    line=$(recorded_line "$rec" "$kind") || fail "the record holds $kind and the vocabulary declares no such kind"
    [ -n "$line" ] || continue
    compared=$((compared + 1))
    n=$(printf '%s\n' "$out" | grep -cxF -- "$line" || true)
    assert_eq "1" "$n" "the $kind line is the record's own text and is printed once: '$line' in: $out"
  done
  [ "$compared" -ge 3 ] || fail "the run recorded $compared kinds with a line — too few to show that a site renders from its record"
  # …and the record is where the header's numbers came from, not a copy written beside the line: the printed header's
  # `items` is the event's field, and the two cannot drift without this case being red.
  assert_contains "$out" "items=0 " "the header's items is printed: $out"
  assert_eq "0" "$(jq -r 'select(.kind == "run-start") | .items' "$rec" | head -1)" \
    "…and it is the number the record carries"
}
case_run_aFreeTextReasonSurvivesTheRoundTrip() {
  # files: tools/loop/lib.sh tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  local p d rec out status reason
  p=$(new_project); d=$(scratch); rec="$d/run-events.jsonl"
  emit_driver "$p" "$rec"
  reason=$(printf 'the quota ran out — "hold on", said the child\nand the run ended')
  status=0
  out=$( ( cd "$p" && bash "$p/.pi/emit.sh" run-end reason="$reason" ) 2>&1 ) || status=$?
  assert_eq "0" "$status" "a reason carrying a quote and a newline is recorded: $out"
  assert_eq "1" "$(jq -s 'length' "$rec")" "the record holds one line for the one fact"
  assert_eq "$reason" "$(jq -rs '.[0].reason' "$rec")" "and the reason reads back whole from the record"
  assert_contains "$(cat "$rec")" '\nand the run ended' "the record carries the newline escaped, as JSON needs it"
  assert_eq "$(printf 'stop: %s\n' "$reason")" "$out" "the printed line is the text the record carries, unescaped"
  assert_not_contains "$out" '\nand the run ended' "and no escape reaches the printed line: $out"
}
case_run_theRunsOwnResidueIsQuarantinedAndTheStartGoesOn() {
  # files: tools/loop/ tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p out status f residue
  d=$(scratch); p=$(new_project)
  # The shape a child leaves behind (issue #1144): a note written with a relative path, so it lands in the project's own
  # tree. It is not work — no owner names a file `.wp<issue>.md` — and before this rule one such file refused every later
  # start: measured, `.wp1111.md` stopped 58 rounds and about 3.5 h on the night of 2026-11-27.
  printf 'a scratch note\n' > "$p/.wp7.md"
  mkdir -p "$p/__pycache__" && printf 'x\n' > "$p/__pycache__/mod.cpython-311.pyc"
  # …and a name no list carries (issue #1148): measured on the project root on 2026-12-01, a child's dot-note whose name
  # the five patterns do not hold. The repository's own dot-entries are tracked, so an untracked one at the root is
  # residue by shape and not by name.
  printf 'the children of one round\n' > "$p/.tmp-children.md"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "0" "$status" "a tree whose only dirt is the run's own residue is not refused: $out"
  assert_contains "$out" "moved its own residue" "and the run says what it moved, by kind"
  [ ! -e "$p/.wp7.md" ] || fail "the residue file was left in the project tree"
  [ ! -e "$p/__pycache__" ] || fail "the cache directory was left in the project tree"
  [ ! -e "$p/.tmp-children.md" ] || fail "a root dot-note the pattern list does not name was left in the project tree"
  [ -n "$(find "$p/.pi/issue-loop/quarantine" -name '.tmp-children.md' 2>/dev/null | head -1)" ] \
    || fail "and it is quarantined by its shape, not by a name a list would have to carry"
  residue=$(find "$p/.pi/issue-loop/quarantine" -name '.wp7.md' 2>/dev/null | head -1)
  [ -n "$residue" ] || fail "the residue is moved into the quarantine, not deleted: $(find "$p/.pi/issue-loop" -name '.wp*' 2>/dev/null | head -3)"
  assert_contains "$(cat "$residue")" "a scratch note" "and it is kept byte for byte"
  assert_contains "$out" ".wp7.md" "the report names the path it moved"
  # …and the start really went on: the pre-screen ran, which is what a refusal never reaches.
  assert_contains "$out" "loop: pre-screen ·" "the round went on to its pre-screen"
  assert_eq "" "$(jq -r '.run.stop.reason // ""' "$f" | grep -v 'residue' || true)" "no stop was recorded for the residue"
  return 0
}

case_run_aGreenCutIsTheItemsDelivery() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf bound_line extra out state branch log d2 p2 out2 state2 log2
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # One bound decides this case, so the round is not restarted first: the run restarts a bound-ended reading once
  # (`LOOP_REVIEW_RESTART_MAX`), and that restart is a case of its own.
  sed -e 's/^LOOP_REVIEW_RESTART_MAX=.*/LOOP_REVIEW_RESTART_MAX=0/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two facts in loop.conf"
  grep -qx 'LOOP_REVIEW_RESTART_MAX=0' "$conf" || fail "this case could not keep the round from being restarted"
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  # The round after the gate ends at the reviewer's own bound and names nothing: the report is the stub's, carrying
  # the line the run reads as the bound and no `VERDICT:` — the shape the 81 turns of item #1137 left behind.
  extra=$(cat <<EOF
case "\$1" in
  reviewer-prompt-1*) printf '%s\\n' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$extra"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review on ) 2>&1 ) ||
    fail "the run itself failed: $out"
  state=$(state_file "$p")
  log=$(cat "$GH_STUB_RECORD")

  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "a round the reviewer's bound ended on a green gate and no BLOCKING: line is the item's delivery: $out"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and the record still says which way the round ended"
  assert_contains "$(jq -r '.items[0].note' "$state")" \
    "the reviewer of round 1 ended at one of its spend bounds and named no BLOCKING: finding" \
    "the closure names the bound it closed over"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_REVIEWER" \
    "quoting the key that fired, from the child's own line"
  assert_contains "$log" "issue close 21" "the item is closed on the tracker"
  assert_contains "$log" "status/fixed-by" "with the fixed-by label"
  assert_contains "$log" "bound:** the reviewer of round 1 ended at one of its spend bounds" \
    "and the closure comment carries it beside the reason"
  merged=$(jq -r '.items[0].merged.sha // ""' "$state")
  [ -n "$merged" ] || fail "the item records no landing: $out"
  git -C "$p" merge-base --is-ancestor "$merged" main ||
    fail "the commit the run landed is not on the base: $out"
  assert_contains "$(jq -r '.items[0].merged.branch // ""' "$state")" "fix/issue-21-" \
    "the branch the round never answered is the one the run landed"
  assert_eq "0" "$(git -C "$p" ls-tree -r --name-only "$merged" | grep -c 'review-round-1-cut' || true)" \
    "and no cut is written on the tree the run landed"

  # The same round with one `BLOCKING:` line in its report is not this case: the bound leaves a cut to resume, and
  # the run lands nothing over a finding it never read.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d2/loop.conf"
  sed -e 's/^LOOP_REVIEW_RESTART_MAX=.*/LOOP_REVIEW_RESTART_MAX=0/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two facts in the second project's loop.conf"
  extra=$(cat <<EOF
case "\$1" in
  reviewer-prompt-1*) printf '%s\\n' 'BLOCKING: the round names finding A' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$extra"
  out2=$( ( export LOOP_CONF="$conf"; run_loop "$p2" --items 1 --minutes 90 --review on ) 2>&1 ) ||
    fail "the second run itself failed: $out2"
  state2=$(state_file "$p2")
  log2=$(cat "$GH_STUB_RECORD")
  assert_eq "cut" "$(jq -r '.items[0].result' "$state2")" \
    "a bound-ended round whose report names a finding stays the item's cut: $out2"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$state2")" "with the bound as its stop class"
  assert_not_contains "$log2" "status/fixed-by" "and nothing is closed over finding A"
  branch=$(git -C "$p2" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the second run left no item branch to read: $out2"
  assert_eq "1" "$(git -C "$p2" ls-tree -r --name-only "$branch" | grep -c 'review-round-1-cut' || true)" \
    "the branch keeps the cut its next run resumes from"

  # …and the restart (issue #1140, review round 1): the first reading names a `BLOCKING:` line and ends at its bound, the
  # reading that replaced it ends at its bound writing none, and the gate is green. The arm reads **both** reports, so the
  # finding the first reading named is still an answer nobody gave — the item keeps its cut and nothing is closed.
  local d3 p3 out3 state3 log3 restart_report first_report
  d3=$(scratch); p3=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d3/loop.conf"
  sed -e 's/^LOOP_REVIEW_RESTART_MAX=.*/LOOP_REVIEW_RESTART_MAX=1/' \
      -e 's/^LOOP_CHILD_TURNS_MAX_REVIEWER=.*/LOOP_CHILD_TURNS_MAX_REVIEWER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the two facts in the third project's loop.conf"
  first_report="$d3/reviewer-first.md"
  restart_report="$d3/reviewer-restart.md"
  printf 'BLOCKING: the round names finding A\n%s\n' "$bound_line" > "$first_report"
  printf '%s\n' "$bound_line" > "$restart_report"
  stub_write "$d3" "$STUB_WORKER_REPORT" "$(cat "$first_report")"
  out3=$( ( export LOOP_CONF="$conf" PI_STUB_REPORT_RESTART="$restart_report"; \
             run_loop "$p3" --items 1 --minutes 90 --review on ) 2>&1 ) ||
    fail "the third run itself failed: $out3"
  state3=$(state_file "$p3")
  log3=$(cat "$GH_STUB_RECORD")
  assert_eq "cut" "$(jq -r '.items[0].result' "$state3")" \
    "a restart that ends at its bound writing nothing does not answer the finding its first reading named: $out3"
  assert_not_contains "$log3" "status/fixed-by" "and nothing is closed over finding A"
}

# The two routes a review round carries were never compared (issue #977). The worker's report names the guideline
# section its work was routed by (`LOOP-ROUTE: <doc> §<id>`, which C6 resolves and #1113 counts the share of), and the
# reviewer derives its own reading set with `check-rule-routes.sh --diff` — and nothing read the difference, so a change
# written against §2 and graded against §4 passed with the misroute invisible. The comparison is a fact for the reader,
# recorded beside the round and printed beside the verdict, and it never stops an item: the way `gateRepeat` and
# `repeatReads` are recorded and gate nothing.
case_run_aDivergentRouteIsPrintedBesideTheVerdict() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/loop/lib.sh tools/loop/prompts/reviewer.md tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p f out d2 p2 f2 out2
  # ── the two routes differ: recorded, printed, and the item closes anyway ─────────────────────────────────────
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT
LOOP-ROUTE: guidelines/Backlog.md §5" 'LOOP-ROUTE: guidelines/Backlog.md §7
VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" \
    "a divergence is a fact for the reader and no verdict: the item closes as it would have ($out)"
  assert_eq "worker §5 · reviewer §7" "$(jq -r '.items[0].metrics.routeDivergence' "$f")" \
    "and the record names both routes it compared, so the number the rate needs exists"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "route divergence: 1 of 1 reviewed item(s) · #21 worker §5 · reviewer §7" \
    "the report prints one line naming both, which no figure carried before"
  # ── the two routes agree: nothing is recorded and no line is printed ────────────────────────────────────────
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT
LOOP-ROUTE: guidelines/Backlog.md §5" 'LOOP-ROUTE: guidelines/Backlog.md §5
VERDICT: PASS'
  out2=$(run_loop "$p2" --items 1 --minutes 90 --review on 2>&1) || fail "the agreeing run itself failed: $out2"
  f2=$(state_file "$p2")
  assert_eq "null" "$(jq -r '.items[0].metrics.routeDivergence' "$f2")" \
    "two routes that agree are no divergence, so nothing is recorded"
  out2=$(run_report "$p2") || fail "the second report failed"
  assert_not_contains "$out2" "route divergence:" \
    "and the report says nothing where there is nothing to say"
}
case_run_aBoundEndedChildOnItsOwnDeliveryIsNotACut() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # A bound that ends the worker on a tree that **is** the item's delivery — the change archived, the tally the tree
  # was measured by green, the report naming no `BLOCKING:` finding — is the delivery and not the item's loss
  # (issue #1160): the rule #1140 landed for the review round, asked of the phase that spends the most.
  #
  # What #271 refuses stays refused: a child the run ended has its tree left uncommitted, because a half-applied
  # mutation is what it was doing. The one tree that is not that is this one, and the commit is what lets the review
  # read the diff at all — measured 2026-12-03, 8 of 17 attempts ended `cut/bound` and one of them (#972) had ended
  # `LOOP-GATE: tests=1325 failures=0 errors=0` with its change archived, and was landed by hand afterwards.
  local d p conf fifo fixture action pid i status out state log gate
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # One bound decides this case: the worker's own turn bound, so the class the item would carry can only be that key.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small worker turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" ||
    fail "this case could not shorten the worker's turn bound in loop.conf"
  # The run's own gate, as the profile names it: the delivery decision's tally is this command run **on the tree the
  # bound-ended child left** (issue #885's measurement), so the fixture has to name one, and it passes.
  gate="$d/delivery-gate.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$gate" || fail "this case could not write the gate stub"
  chmod +x "$gate" || fail "this case could not make the gate stub runnable"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
  # The worker's report is the success fixture: the change it archived, the green tally it measured, and no
  # `BLOCKING:` line — the three facts the commit above reads, and the fourth is the bound the run itself records.
  stub_success "$d"
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
# The child the run ends: it archives the change and writes the fix, then reports turns until the run's own bound ends
# it — which is the tree #1160 is about, and the reason this action is the worker's own and not a bare turn writer.
case "\$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\\n' > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the fix\\n' > demo-fix.txt
    ;;
esac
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
  log=$(cat "$GH_STUB_RECORD")

  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $out"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" \
    "the round the worker's bound ended left the item's own delivery, so the item is done and not cut: $out"
  assert_eq "" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "and carries no stop class, because a bound is not a finding about the item"
  assert_eq "" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "and no bound key either: the figure belongs to a cut, and this item was delivered"
  assert_contains "$(jq -r '.items[0].note' "$state")" \
    "ended at one of its spend bounds and named no BLOCKING: finding" \
    "the closure names the bound it closed over"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_WORKER" \
    "quoting the key that fired, from the child's own line"
  assert_contains "$log" "issue close 21" "the item is closed on the tracker"
  assert_contains "$log" "status/fixed-by" "with the fixed-by label"
  assert_contains "$log" "bound:** the worker ended at one of its spend bounds" \
    "and the closure comment carries the sentence beside the reason"
  # The commit the bound would have withheld is the one the review read the diff from (#1160, and what #271 never had).
  merged=$(jq -r '.items[0].merged.sha // ""' "$state")
  [ -n "$merged" ] || fail "the item records no landing: $out"
  git -C "$p" merge-base --is-ancestor "$merged" main ||
    fail "the commit the run landed is not on the base: $out"
  assert_eq "1" "$(git -C "$p" ls-tree -r --name-only "$merged" | grep -c 'demo-fix.txt' || true)" \
    "the tree the bound-ended child left is the tree that landed"
  assert_eq "1" "$(git -C "$p" ls-tree -r --name-only "$merged" | grep -c 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' || true)" \
    "with the change it archived in it"
  assert_contains "$out" "end-item taken for a bound-ended child whose tree is the item's delivery" \
    "and the run says which commit decision it took and why"

  # …and the same round with a red tally is not this case: the run commits nothing over a tree whose measurement
  # failed, the item keeps its cut, and its bound is recorded as it always was.
  local d2 p2 out2 state2 gate
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d2/loop.conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record the second project's turn bound"
  gate="$d2/failing-gate.sh"
  printf '#!/usr/bin/env bash\nexit 1\n' > "$gate" || fail "this case could not write the second gate stub"
  chmod +x "$gate" || fail "this case could not make the second gate stub runnable"
  printf 'LOOP_GATE_CMD=%s\n' "$gate" >> "$conf"
  stub_success "$d2"
  sed -i 's/^LOOP-GATE: .*/LOOP-GATE: tests=1 failures=1 (fixture)/' "$d2/worker-report.txt" ||
    fail "could not redden the worker's own tally in the second project"
  export PI_STUB_ACTION="$d2/turn-child.sh"
  cp "$action" "$d2/turn-child.sh" || fail "could not reuse the turn-writing action in the second project"
  fifo="$d2/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p2" --items 1 --minutes 90 --review off > "$d2/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child of the second project never started"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the second run was still waiting after 60 s on a child past its recorded bound"
  fi
  wait "$pid"; exec 8>&-
  out2=$(cat "$d2/out")
  state2=$(state_file "$p2")
  assert_eq "cut" "$(jq -r '.items[0].result' "$state2")" \
    "a red tally keeps the cut the bound leaves: $out2"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state2")" "with the bound as its stop class"
  assert_eq "LOOP_CHILD_TURNS_MAX_WORKER" "$(jq -r '.items[0].boundKey // ""' "$state2")" \
    "and the key the bound is recorded in"
  assert_not_contains "$out2" "end-item taken for a bound-ended child" \
    "and no commit is taken over a tree whose measurement failed"
  assert_eq "0" "$(git -C "$p2" ls-tree -r --name-only main | grep -c 'demo-fix.txt' || true)" \
    "nothing of that tree reached the base"
  return 0
}
case_run_resetWorktreeRestoresTheWriteBitItNeeds() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  # The shape a case's own scratch leaves behind (issue #1152): `MapSourceSwitchTest` clears its fixture directory's
  # write bit and never puts it back, and a directory at 0555 cannot be emptied — so every entry inside it answers
  # `Keine Berechtigung`, the clean that discards the leftovers refuses, and the run ends as a usage error. Measured
  # on the night of 2026-12-02: `Warnung: Fehler beim Löschen von .tmp/junit*/junit*/maps/berlin/map.lib` immediately
  # before `loop: run: could not clean the kept worktree`.
  mkdir -p "$p/.pi/worktrees/loop/.tmp/junit1/junit2/maps/berlin"
  printf 'x\n' > "$p/.pi/worktrees/loop/.tmp/junit1/junit2/maps/berlin/map.lib"
  printf 'x\n' > "$p/.pi/worktrees/loop/.tmp/junit1/junit2/maps/berlin/.source.json"
  chmod 555 "$p/.pi/worktrees/loop/.tmp/junit1/junit2/maps/berlin"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "0" "$status" "a directory without its write bit does not refuse the repair: $out"
  assert_not_contains "$out" "could not clean the kept worktree" "and the clean is not the run's end"
  [ ! -e "$p/.pi/worktrees/loop/.tmp" ] || fail "the tree a case left read-only survived the repair"
  assert_contains "$out" "reset-worktree" "the repair names itself"
  assert_eq "" "$(git -C "$p/.pi/worktrees/loop" status --porcelain)" "the kept worktree is clean again"
}

case_run_theWorkerArmIsTheChildsOwnBody() {
  # files: tools/loop/child.sh tools/loop/layout.tsv tools/loop/phases.tsv tools/loop/prompts/ tools/loop/run.sh tools/loop/shared.tsv tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  # The item arm's worker is one body in the file its `phases.tsv` row names (issue #1226): the work package, the two
  # prompts rendered beside it and bound-checked, the child and the step that records its exit. The row at order 4 has
  # named `child.sh` since #1183 while the body stood in the entry, and the entry keeps only the `progress` site that
  # reports the phase.
  #
  # The case enters the run at that arm, with the suite's own stub child, and reads what the arm left: the package, the
  # reference and the prompt it rendered, the report the child wrote, and the `step A` record the arm's last line makes.
  # The three declarations are read too, because they are what keeps the body where the row says it is: the file holds
  # the function, the entry calls it once, and `layout.tsv` owns the name.
  local d p item arm entry owner out
  d=$(scratch); p=$(new_project)
  item="$p/.pi/issue-loop/items/21"
  out=$(run_one_item "$p" "$d" --review off 2>&1) || fail "the run did not finish: $out"
  assert_contains "$(cat "$item/work-package.md" 2>/dev/null)" "<<<ISSUE_TEXT" \
    "the arm rendered the work package it hands the child"
  [ -f "$item/worker-reference.md" ] || fail "the arm rendered no reference beside the prompt"
  assert_contains "$(cat "$item/worker-prompt.md" 2>/dev/null)" "$item/worker-reference.md" \
    "the prompt names the reference the arm rendered for it"
  assert_not_contains "$(cat "$item/worker-prompt.md" 2>/dev/null)" "{{" \
    "and every placeholder of it was filled, which is what the arm's bound check reads"
  [ -f "$item/worker-report.md" ] || fail "the child the arm started wrote no report"
  assert_eq "1" "$(jq -r '[.steps[] | select(.phase == "A" and .name == "worker" and .status == "ok")] | length' \
    "$(state_file "$p")")" "the arm recorded the step its child ended on"
  arm="$LOOP_ENGINE/child.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^worker_phase\(\)' "$arm")" "the arm's body is a function of the file its row names"
  assert_eq "1" "$(grep -c -x '  worker_phase' "$entry")" "the entry enters the arm through one call, and reports the phase"
  owner=$(awk -F'\t' '$1 == "item" && $6 == "4" { print $2 }' "$LOOP_ENGINE/phases.tsv")
  assert_eq "child.sh" "$owner" "the item arm's row names the file that performs it"
  assert_contains "$(awk -F'\t' '$1 == "child.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "worker_phase" \
    "and the layout row owns the name the body defines"
}

case_run_theContinuationArmIsTheChildsOwnBody() {
  # files: tools/loop/tests/fixtures/pi tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/layout.tsv tools/loop/leftovers.sh tools/loop/phases.tsv tools/loop/prompts/ tools/loop/run.sh tools/loop/shared.tsv tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # The item's continuation — the run's deadline, the kept patch the ended worker left, the continuation prompt and the
  # child it starts, the step that child ended on and the ceiling that ends the chain — is one body in the file its
  # `phases.tsv` row names (issue #1227), the way the pre-screen, the worktree and the worker arms were lifted before it
  # (#1183, #1185, #1226). The `item` row at order 5 has named `child.sh` since #1183 while the body stood in the entry,
  # and the entry keeps the `progress item` site that reports the phase.
  #
  # The case enters the run at that arm: the stub worker is held past the checkpoint, so the run continues the item
  # itself, and what the arm left is read — the continuation's report, the step it ended on, the child it started —
  # beside the declarations that keep the body where the row says it is.
  local d p fifo fixture action pid i status out f log arm entry owner
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '%s\n' \
    'LOOP-VERDICT: skipped' \
    'LOOP-SKIP-VERDICT: needs-diagnosis' \
    'LOOP-ROOT-CAUSE: the continuation read the work the split left, and what the item owes is a diagnosis' \
    'LOOP-RED-TEST: none — the continuation changed nothing' > "$d/continuation-report.txt"
  export PI_STUB_REPORT_CONTINUATION="$d/continuation-report.txt"
  # The worker's own reading is above the checkpoint and far below the stop of 200 000: the split is what this case
  # enters the arm through, and the continuation it starts reads nothing, so the chain ends with that child's answer.
  fixture="$d/events.jsonl"
  cat > "$fixture" <<'JSON'
{"type":"turn_end","message":{"role":"assistant"},"usage":{"input":95000,"output":10,"cacheRead":0,"cacheWrite":0}}
JSON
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
    fail "the worker that crossed the checkpoint was not continued: no continuation child was started"
  }
  printf 'go\n' >&8 2>/dev/null || true
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "the run that continued the item ends cleanly: $out"
  [ -f "$p/.pi/issue-loop/items/21/worker-continuation-report.md" ] \
    || fail "the arm left no transcript of the continuation it started"
  f=$(state_file "$p")
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-checkpoint")] | length' "$f")" \
    "the step the arm records is the checkpoint's own: $out"
  log=$(cat "$PI_STUB_LOG")
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-continuation.md$' <<<"$log" || true)" \
    "and exactly one continuation child was started from the work the bound left"
  arm="$LOOP_ENGINE/child.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^continuation_prep\(\)' "$arm")" \
    "the attempt's patch, reason and prompt are a function of the file its row names"
  assert_eq "1" "$(grep -c -E '^continuation_phase\(\)' "$arm")" "and so is the child that continues it"
  assert_eq "1" "$(grep -c -x '    continuation_prep' "$entry")" "the entry enters the first through one call"
  assert_eq "1" "$(grep -c -x '    continuation_phase || break' "$entry")" \
    "and the second, whose non-zero answer is the chain's end"
  owner=$(awk -F'\t' '$1 == "item" && $6 == "5" { print $2 }' "$LOOP_ENGINE/phases.tsv")
  assert_eq "child.sh" "$owner" "the continuation's row names the file that performs it"
  assert_contains "$(awk -F'\t' '$1 == "child.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "continuation_prep" \
    "and the layout row owns the names the bodies define"
  assert_contains "$(awk -F'\t' '$1 == "child.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "continuation_phase" \
    "both of them"
  assert_eq "child.sh run.sh" "$(awk -F'\t' '$1 == "continuation_prep" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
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
