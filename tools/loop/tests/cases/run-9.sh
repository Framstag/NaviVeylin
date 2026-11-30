# run-9 — the `run#` group's bodies 187.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# A cut that keeps work is gated before the item ends (issue #885). The run of 2026-11-13T05:47:11Z cut #862 at
# 200 297 tokens and #875 at 205 503 — 38.0 Mtok with no verdict — kept both patches and recorded no gate result for
# either, so the caller owed two resume actions and nothing measured about the work that exists; the recorded precedent
# for a patch applied one run later is that it fails on a base that has moved (2 of 2). The gate therefore runs on the
# tree the cut left, **before** the item ends, and the item still ends `cut`: a gate result is recorded beside the cut
# and is not a verdict, so incomplete work is not manufactured into `blocked`. This case reaches the #851 ceiling — the
# worker is cut at the context bound and its one continuation is cut the same way — and holds the run's own gate as a
# stub, which is what makes the two facts it asserts measurable: the gate ran in the change root the child wrote to,
# and the item's record carries its result beside the cut.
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
# A reading phase is bounded by what that phase may read, not by the item's one number (measured 2026-11-10). Over the
# day's three runs 19 items were attempted and 9 recorded `cut`, 8 of them at a largest context of 199 178–211 475
# against the recorded 200 000, while the six that closed read 114 522, 116 750, 155 145, 174 700, 191 637 and 192 886
# — the stop sat inside the population that finishes — and every one of the eight belonged to a role whose work **is**
# reading the item. A role therefore reads its own key first (`LOOP_ITEM_CONTEXT_MAX_<ROLE>`, the shape its turn bound
# already has) and the item's where it records none. This case records the item's key below the reviewer's reading and
# leaves the reviewer's shipped key above it: the round must answer, where the tree before this change ended it at the
# item's number and recorded the cut.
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
  export LOOP_CONF="$conf"
  # The worker reads 150 000 — under the item's key — and returns; the reviewer reads 200 000, over the item's key and
  # under its own, and answers.
  printf '{"type":"message_update","usage":{"input":150000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/worker.jsonl"
  printf '{"type":"message_update","usage":{"input":200000,"output":10,"cacheRead":0,"cacheWrite":0}}\n{"type":"turn_end","message":{"role":"assistant"}}\n' > "$d/reviewer.jsonl"
  action="$d/context.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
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
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer read past the item's key is not a failed run"
  assert_contains "$out" \
    'item-context-bounds=worker:160000,worker-gate:160000,worker-tail:160000,worker-rework:250000,reviewer:250000,reviewer-pre-gate:160000' \
    "the header names every role's own context bound, so the bound a run enforces is the bound it prints"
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
# The recorded `0` is the switch here too (issue #760): a project whose children should be bounded by their turns
# and their clock alone records `LOOP_ITEM_CONTEXT_MAX=0`, as the turn bound's `0` disables that one and the token
# warning's `0` records no band. The child here grows its context past the bound the other case records and then
# outlives the two-second wall clock this case records, so which bound ended it is readable in the transcript: the
# clock's, never a context bound that is off.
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
# An undeclared kind is not a typo the run prints past: the record would be missing an observation while the run
# reported success, which is the whole defect this change is about, so the writer stops the run (exit 3, design D4)
# and names the kind it was handed.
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
# The other half of the same rule: a kind the vocabulary declares, handed without a field it declares, is not
# recordable either — a row whose field is missing renders `%s` for a value nobody handed.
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
# Three events past a 50-byte bound: the third emit finds the file already past it, keeps the older events and opens
# the new file with the event that says the record it now holds is a lower bound.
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
# The events the rotation replaced are kept, not dropped: a reader that finds `<file>.1` reads what the new file no
# longer holds, and the newest fact is in the new file and in neither of the older places.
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
# The bound is a recorded value and not a constant buried in the writer: `loop.conf` carries it, and the writer's own
# fallback — what a caller that records nothing gets — is the same number, so the two cannot drift into "the bound the
# project set" and "the bound the writer used".
case_run_theBoundIsARecordedValue() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/loop/events.tsv
  local conf default
  conf=$(sed -n 's/^LOOP_RUN_EVENTS_MAX_BYTES=\([0-9][0-9]*\).*/\1/p' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$conf" ] || fail "loop.conf records no LOOP_RUN_EVENTS_MAX_BYTES"
  default=$(sed -n 's/^LOOP_EVENT_DEFAULT_MAX_BYTES=\([0-9][0-9]*\)$/\1/p' "$LOOP_ENGINE/lib.sh" | head -1)
  assert_eq "$conf" "$default" \
    "an unset key falls back to the default the writer names, and that default is the recorded one"
}
# No event carries a position (guidelines/Logging.md §2): an item and a phase are what a fact is about, and a value
# that looks like a coordinate pair is refused at the call site, so the rule holds for a caller the vocabulary cannot
# check ahead of time.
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
# The header is a fact, so it is printed once and recorded once, from one call (issue #894, D3). A run that printed
# its flags and recorded something else is the defect the change is about, so the case compares the line a reader
# greps against the record the report counts: the same `items`, the same bound, and the path of the file it wrote.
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
# The other half of the rule (the change `the-print-sites-are-converted`, D2): a site that prints a run fact renders
# its line from the values it recorded, so the line a reader reads is the record's own text and no second composition
# sits beside it. The case takes every kind the run wrote, renders the vocabulary's format with the values the record
# carries, and asks the run's own output for that line exactly once — a line the record would not reproduce is a site
# that composes its text twice.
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
# A reason the run did not write is free text — a quote, a comma, a newline — and it reaches the record whole and the
# line unescaped (the change `the-print-sites-are-converted`, case `run#aFreeTextReasonSurvivesTheRoundTrip`): the
# record is JSON lines and the escape is JSON's, so the reader of the printed line sees the text and the reader of the
# record reads it back.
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
# The chain the checkpoint draws has a cap, and the cap is the run's to read (issue #1022).
# `LOOP_ITEM_CONTINUATIONS_MAX` is how many times one item's session chain may be continued: a continuation that
# reaches the checkpoint is the same item spending the same per-turn cost, so a run that bounded only the first
# worker left every item's context in the band it reached before the checkpoint existed. `0` is the ceiling this
# project ran before #851 — the checkpoint ends the worker and nothing is continued — and it is the arm that tells
# a tree reading the key from one carrying a constant, because a run that always continues once starts a child
# here where none may be started.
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
