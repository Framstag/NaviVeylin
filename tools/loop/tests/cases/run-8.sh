# run-8 — the `run#` group's bodies 175.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# A role whose key is `0` runs unbounded (issue #784), and the item's total is still counted and reported: the bound
# is the phase's, so switching one phase's off must not switch another's on, and the item's total is what the
# report's `calls:` line reads (`metrics.calls`, `metrics.turns`) and what `LOOP_ITEM_TOKENS_WARN` bands — a
# warning's business, not a stop's. This case records the worker's key as `0` beside an item pot of one turn, which
# the tree before this change reads and this one does not: the child takes its three turns, the item closes, and the
# state and the report carry the total of three.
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
# A turn is not a unit of cost (issue #760): every turn re-reads the whole conversation, so the same turn count
# costs 40 k or 240 k depending on how far the context has grown, and the turn bound above therefore fires at a
# price it cannot see. Over this project's 300 recorded items (`.pi/issue-loop/run.json` and `runs/*.json`,
# 2026-11-05, `jq -r '.items[]?.metrics.context'` over both and one `sort -n | awk`): the largest context per item
# is p50 107 669, p75 143 124, p90 174 984, p95 191 815, maximum 244 764 — a child at 200 000 pays 1.86x the
# archive's median turn for every turn it still takes. The bound is the recorded `LOOP_ITEM_CONTEXT_MAX`, read from
# the usage records the child's own stream carries, in the same whole second as the wall clock. This case does not
# wait for it: the child appends a fixture stream whose context grows past the recorded value and then blocks, so a
# tree that reads neither the key nor the stream leaves the run waiting until the case's own bound ends it.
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
# The other half of the same rule (issue #851): the continuation is not a bookkeeping line, it is a child that reads the
# work the bound ended and whose answer decides the item. The run of 2026-11-11T11:37:08Z cut #847 at 200 174 tokens and
# #839 at 200 869, kept 1 010 460 B and 1 323 610 B of their work in their own patches, closed neither, and stopped 435
# min before its deadline with both patches in hand — and the next run applied neither (2 of 2, the base had moved). A
# child that is continued in the run that cut it is a phase of that run; the same patch one run later is a coin toss.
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
# A continuation the same ceiling ended is the item's shape and not a second cut (issue #956). The run of
# 2026-11-17T10:58Z → 16:25Z continued four items from a killed run's kept patch (#917, #950, #894, #911) and paid
# 78.7 Mtok of its 120.3 Mtok for none of them: each of the four reached a reading of 142 576–143 943 against the
# recorded 143 124, the guards recorded `blocked` with `bound` beside it, and the next run picked the same item up at
# full size. Two children the ceiling ended have measured the item's *size*, not a phase's progress, so the run stops
# it on the shaping verdict `too-wide` — a hold, not a question — and names the ceiling and the phases that child
# listed, which is what a person reshapes the item from.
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
    fail "the run cut the worker at the checkpoint and started no continuation from the work it kept: $(cat "$d/out")"
  }
  # The continuation is held on the fifo rather than released: the crossing it wrote is what the run's wait reads, so
  # the ceiling ends it and the item is decided by the run instead of by a report that child would print next.
  for i in $(seq 1 600); do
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
  assert_contains "$note" "sections 2.2-2.6, 3.x and 4.x do not fit one child's context bound" \
    "and carries the phases the child itself listed"
  assert_eq "null" "$(jq -r '.items[0].stopReason // "null"' "$f")" \
    "no bound rides beside it, because the verdict is the item's shape and not the clock's cut"
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-shaping" "the item is marked for the shaping inbox"
  assert_contains "$(cat "$GH_STUB_RECORD")" "status/on-hold" "and held, which is the label a shaping verdict writes"
  assert_eq "0" "$(grep -c 'agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "while no decision label is written: a hold is not a question"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a held item"
  return 0
}
# The checkpoint the profile records is not only a line (issue #856): the item's first worker is ended there, below
# the stop, and the run continues it exactly as it continues a worker the stop ended (issue #851) — one child, the
# kept work applied onto the branch's HEAD, and a step name that says which reading ended the first session. The
# item's run of 2026-11-11T11:37:08Z cut #847 at 200 174 tokens after 142 turns and #839 at 200 869 after 125 —
# 44.1 % of its 75 442 305 tokens — and both had crossed the recorded 143 124 well before that. This case holds the
# worker below the stop and above the checkpoint, so the split is the only reason the run can continue it.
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
# A continuation is a **new session** on the same tree: not one path the process before it read is in its context, and
# the item's own ledger — the file the adapter writes beside the item's stream, one line per path its children were
# handed — is the only record of them (issue #1084). The skeleton named the tree, the patch and what is still owed, and
# nothing named that file, the report the first process wrote or the notes it left in the scratch directory, so the
# second process re-read what the first one had walked and paid for every path of it again. The path this case asserts
# is the one the adapter exported to the first child (`LOOP_TOOL_RESULT_LEDGER`) and not a spelling typed here, so a
# ledger renamed in the adapter is a red case rather than a prompt naming a file nothing writes.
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
# The checkpoint is the split's own reading, not the p75 it was drawn at (issue #1003). A split pays the session's
# baseline a second time and saves only the turns after the crossing, so the reading most items reach is not the
# reading that saves the most: drawn at the p75, the one item in four that reaches it has already paid the expensive
# window before the split, and the split saves only what comes after it. This case pins 90 000 and holds the child at
# 95 000 — between the recorded checkpoint and the old p75 of 143 124 — which is the reading a p75 checkpoint let run
# on to the stop having saved nothing.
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
  grep -qx 'LOOP_ITEM_CONTEXT_MAX=200000' "$LOOP_CONF" \
    || fail "loop.conf records no 200000 stop beside the checkpoint"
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
# …and the other half of #1022's extension, reversed by the measurement of 2026-11-24 (issue #1074): the checkpoint
# bounds the item's **worker**, and the continuation the split hands it to runs on to the stop. A continuation is a fresh session, so it
# pays the baseline again and re-reads the documents the first worker spent its window on — a checkpoint applied to it
# ends it on the reading the split exists to carry over. Measured on the first four items after
# `LOOP_TOOL_RESULT_AGE_TURNS=0`: every worker crossed 90 000 by a few hundred tokens (90 188, 90 147, 90 532, 91 140)
# and each continuation crossed the same value about two minutes later on its own re-reading, so #956 wrote `too-wide`
# for three items whose work was still uncommitted in the tree. The case holds the continuation's own stream above the
# checkpoint and below the stop: a phase test that splits it ends the item at 90 000 as `too-wide`, and the assertions
# below read the item taking its continuation's answer instead.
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
# …and the half the ceiling needs (issue #856): a worker that stays below the recorded checkpoint keeps its one
# session. Without this case the split could be made unconditional at every reading and the case above would still
# pass, which is the shape a mutation on the comparison would find.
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
# …and the split is taken only from a child that has something to continue from (issue #856): a worker that reaches
# the checkpoint having written nothing is not ended there, because the continuation is the kept patch applied onto
# the branch's HEAD and an empty patch is no continuation — ending it would cut the item at 90 000, below the
# recorded stop of 200 000, which is the bound #836 refused to lower. The case holds the child past its crossing, so
# a tree that splits on the reading alone ends it and the assertions read that as the cut it is.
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
# A child's bound is decided by a reading of that child's own lines (issue #1010). Every child of an item appends to
# one stream, and the adapter rotates that stream when it passes `LOOP_CHILD_EVENTS_MAX_BYTES` — so the line count a
# child is seeded with can name no line of the file a moment later. Item #1004's gate child was ended 28 s in on
# 201 443 tokens the round before it had read, while its own turns never passed 23 580, and the run's own record of
# that item (`runs/2026-11-21T19:40:37Z.json`, `.items[].metrics.streamRotation.droppedBytes=8230492`) shows the stream
# rotated under the gate child: `child_context`'s reset then read the whole surviving stream as this child's own.
# Staged here: the round before the gate reports 201 443 — past the item's bound, under its own role's 250 000 — the
# gate child's own reading is 150 000, up to the checkpoint and below the stop, and the stream shrinks to its records
# exactly as the rotation leaves it. The gate child must run to its own end, and the run must name 150 000, which is
# the number a tree that re-reads the earlier session cannot print: it ends the child on 201 443 instead.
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
# …and the arm that leaves the item alone (issue #851): a cut whose kept work does not apply is still `cut`, with the
# non-apply recorded and no continuation started. The applier's own answer decides it, exactly as it does for a later
# run (#754), so a worker the bound ended before it wrote anything — the patch is then the header `keep_leftovers`
# always writes and no hunk at all — costs the item its continuation and not its record.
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
