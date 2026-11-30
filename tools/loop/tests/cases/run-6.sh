# run-6 — the `run#` group's bodies 130.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# A second review round is owed by a refusal that **named** something (issue #1085). In the window from 2026-11-24
# the reviewer is 12 sessions and 63.7 Mtok, and 8 of those sessions end at exactly
# `LOOP_CHILD_TURNS_MAX_REVIEWER` turns with no refusal in any of them: the bound ends the reading, not the item, and
# the round that follows a refusal is started whatever that refusal wrote — so an item whose round named no line pays
# a second bound for nothing. What a worker pass can act on is the finding, not the count of findings: every
# `VERDICT: FAIL` report in the archive carries a `BLOCKING:` line, so the count is not where the pointer is, and the
# line is read whether it stands at line start or is wrapped in emphasis (#1042's round 1-restart writes its one
# finding as `**BLOCKING: …**`, and the round after it passed). A round 1 that names a line keeps its round 2
# unchanged; a round 1 that names nothing ends the item as a refusal, and the round nobody owed is written on it.
case_run_aReviewThatNamedNothingTakesNoSecondRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f d2 p2 f2 log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The refusal names the two lines it refuses, so the round it buys is taken exactly as it was (#205).
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: `tasks.md:2.1` marks the scenario done and names no case for it
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a refusal that named a finding bought no second review round"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "the round a named finding pays for is still taken"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and the second refusal still blocks the item"
  # The same refusal in the shape the archive holds: the count is stated and no `BLOCKING:` line is. It named nothing,
  # so the round after it has nothing to answer and is not taken — and the item says which round it did not take.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ ! -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a report that counted a finding and named none bought a second review round"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a round that named nothing is the item's last round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "the refusal still blocks the item"
  assert_eq "refused" "$(jq -r '.items[0].stopReason' "$f2")" "and still names the refusal as what stopped it"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "named no finding" \
    "the item's own text says the round refused without naming one"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "takes no round after it" \
    "and that the round it would have paid for was not taken"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" \
    "the worker's two children and one reviewer, and no rework worker for the round nobody owed"
  # The older shape says the same thing: a report with no count line at all refuses the change (#205) and, naming
  # nothing, buys no round either.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ ! -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a report with no count line bought a second review round"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a report with no count line refuses the item in one round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "and the item is blocked, not closed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "a refusal that named nothing is still escalated to a person"
  # The emphasis a reviewer put around the line is not a fact about the finding, and the archive writes it that way:
  # #1042's round 1-restart states `LOOP-BLOCKING: 1` and writes its finding as `**BLOCKING: the delta's scenario …**`
  # (lines 19 and 118), and the round after it passed; #999's round 2 does the same. Read as "named nothing", the
  # round the first of them paid for would be skipped — the one direction this guard must not fail in — so the line's
  # first word is the vocabulary's whatever markdown wraps it, and the round is taken.
  d2=$(scratch); p2=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" '**BLOCKING: `specs/ui/spec.md:41` states a clause the change does not carry**
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p2" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f2=$(state_file "$p2")
  [ -f "$p2/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a refusal that named its finding in bold bought no second review round"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f2")" \
    "a finding wrapped in emphasis is still a finding, and still pays for its round"
}
# A report that stops mid-sentence is an answer that never arrived, and the run used to read it as a refusal
# (#224). Item #81's round-2 report ended `… and the post-restore gre` — no `VERDICT:`, no count line, no final
# newline — while its own text recorded all seven delta scenarios PASS and round 1's blocking finding as closed;
# the run took another worker round and recorded the item `blocked`, which is the same record a reviewer that
# refused the change leaves, and the same escalation a reviewer that said nothing leaves. The shape of the
# answer decides it, not its content: a cut answer ends mid-word and lacks the line the prompt asks for last, so
# the round is retried once, the item closes on the answer that arrived, and the cut attempt stays as evidence.
case_run_aCutReportIsRetriedInsteadOfRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The answer as it reached the file: every scenario PASS, the earlier finding closed, then the cut.
  printf 'Scenario 1 PASS, 2 PASS, 3 PASS, 4 PASS, 5 PASS, 6 PASS, 7 PASS, round 1 closed, and the post-restore gre' \
    > "$d/reviewer-cut.txt"
  printf 'VERDICT: PASS\n' > "$d/reviewer-complete.txt"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # Round 1's reviewer is cut on its way to the file, and so is round 2 — the path HEAD takes, where the cut
  # round reads as a refusal and buys a second worker. The one retry after round 1 is the answer that arrives.
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  reviewer-prompt-1.md|reviewer-prompt-2.md) cp "$d/reviewer-cut.txt" "$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-retry.md) cp "$d/reviewer-complete.txt" "$PI_STUB_REPORT_REVIEWER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  # The answer that did arrive decides the round.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "an answer cut in transport does not block the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "the item closes on the retried answer"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "a retried answer is the same round, not a new one"
  # What the run did about it, in words a person reads without opening the transcript.
  assert_contains "$out" "the round 1 answer was cut short" "the run says why it read no verdict"
  assert_contains "$out" "retrying the round once" "and that it retried instead of escalating"
  # Both answers stay: the cut one is the evidence that the transport lost it, the other decided the round.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1.md" ] || fail "the cut answer was not kept as evidence"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1-retry.md" ] || fail "the retried answer was not kept"
  assert_eq "4" "$(grep -c '^invocation' "$PI_STUB_LOG")" "the worker's two children, the cut reviewer and its one retry"
  # Nothing is escalated: the owner is not asked to decide about work that passed.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no decision is asked for"
  assert_not_contains "$log" "status/on-hold" "and the item is not put on hold"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "the item is closed"
}
# The retry is one, and it is not an unbounded wait: an answer cut twice is the transport's failure, so the
# round produced no verdict at all and the item must say that. What it must not say is what a reviewer's refusal
# leaves — "the change failed its last review round" — and the branch must carry no review-failure marker, or a
# later run refuses to adopt a change no reviewer ever refused (#224).
case_run_aReportCutTwiceBlocksAsTheTransportsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  printf 'Scenario 1 PASS, 2 PASS, 3 PASS, and then the answer stop' > "$d/reviewer-cut.txt"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # Every reviewer invocation is cut, so the one retry is cut too and there is no third attempt.
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  reviewer*) cp "$d/reviewer-cut.txt" "$PI_STUB_REPORT_REVIEWER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  note=$(jq -r '.items[0].note' "$f")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "an answer cut twice blocks the item"
  assert_contains "$note" "cut short twice" "and the reason is the transport, not a refusal"
  assert_not_contains "$note" "last review round" "the item is not recorded as a change its reviewer refused"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "the retry is one, and it is not a second review round"
  assert_eq "4" "$(grep -c '^invocation' "$PI_STUB_LOG")" "the worker's two children, one reviewer and its one retry"
  [ ! -f "$p/.pi/issue-loop/items/21/worker-prompt-round2.md" ] ||
    fail "a second worker round was taken for an answer that never arrived"
  [ -z "$(find "$p/.pi/worktrees/loop/openspec/changes" -name 'review-failed-round-*.md' 2>/dev/null)" ] ||
    fail "a review-failure marker was written for a round no reviewer decided"
}
# A closing block a reviewer writes as inline code is a complete answer (#793). Measured 2026-11-06 on item #788:
# both of that item's pre-gate reports ended `` `LOOP-BLOCKING: 3` `` then `` `VERDICT: FAIL` ``, each with its own
# closing backtick and the adapter's newline, and the run read both as cut answers — it recorded the item `blocked`
# and escalated "the round's answer never arrived, so no reviewer refused this change" while the report in hand
# carried three blocking findings. So the closing line is read where it stands, fence or no fence: the answer is
# complete, and the count inside the fence is the count the round is decided by.
case_run_aFencedClosingBlockIsACompleteAnswer() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A refusal that blocks nothing, written the way item #788's round wrote it: the closing block in inline code.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: none — every task the change claims done names the case that holds it
NOTE: the design cites the guideline section by paragraph rather than by its heading
`LOOP-BLOCKING: 0`
`VERDICT: FAIL`'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_not_contains "$out" "answer was cut short" "a fenced closing block is not an answer the transport cut"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-1-retry.md" ] ||
    fail "the round was asked again although its answer arrived whole"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the round is read once, as the round it is"
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the count inside the fence is the count that decides it"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "so a fenced refusal with a zero count closes the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "cites the guideline section by paragraph" \
    "and the note beside the fenced block reaches the item"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" \
    "the worker's two children and one reviewer, and no retry child"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no decision is asked for about work that passed"
}
# The escalation is what a person reads, so it carries the decision the reviewer already worked out: the
# question, the options and the recommendation (#186). The reason alone ("a decision is needed") is what the
# owner had to reconstruct.
case_run_escalationCarriesTheDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: FAIL
LOOP-CORRECTIONS-ONLY: no
LOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "**The decision:**" "the escalation names the decision it asks for"
  assert_contains "$log" "recommended: apply the corrections" "including the reviewer's recommendation"
  # The run's own retry/abandon sentence belongs to the block with no reviewer decision, and the two are
  # mutually exclusive: appending it here would put two questions on one item (issues #225, #194).
  assert_not_contains "$log" "retry the item, or abandon it" "and not the run's own question beside it"
}
# Both sources can answer, and the reviewer's answer is the one that counts (#960): the round read the diff the block
# is about, so its options name what it refused, where the worker's name what the worker found. A reading of "the
# worker's decision is the fallback" as "the worker's decision wins" would pass every other case in this family and
# hand the owner the older question — that is what this case is for, and mutation `29.6` is its red proof.
case_run_aReviewersDecisionOutranksTheWorkers() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 (fixture)
LOOP-DECISION: the workers fork: ship it as it stands, or rework the surface | recommended: rework the surface' \
    'VERDICT: FAIL
LOOP-CORRECTIONS-ONLY: no
LOOP-DECISION: the reviewers fork: apply the corrections, or abandon the item | recommended: apply the corrections'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" 'apply the corrections, or abandon the item' \
    "the escalation quotes the decision the review round worked out"
  assert_not_contains "$log" "the workers fork" \
    "and not the older one the worker wrote before the round read the diff"
  assert_not_contains "$log" "retry the item, or abandon it" "nor the run's own sentence beside two real questions"
}
case_run_mayCloseNoLeavesTheIssueOpen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" --may-close no >/dev/null || fail "the run failed"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label status/fixed-by" "the item keeps its fixed state"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the evidence comment is still posted"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item stays open"
  assert_eq "skipped" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure is recorded as skipped"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the work itself completed"
}
case_run_metricsRecordedPerItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  f="$(state_file "$p")"
  assert_eq "1" "$(jq -r '.items | length' "$f")" "one item was recorded"
  assert_eq "true" "$(jq -r '.items[0].metrics.wallSeconds > 0' "$f")" "a positive wall time"
  assert_eq "0" "$(jq -r '.items[0].metrics.piExit' "$f")" "the child's exit status"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the review rounds"
  assert_eq "true" "$(jq -r '(.items[0].metrics.gate | length) > 0' "$f")" "the gate tally the child reported"
  assert_eq "true" "$(jq -r '.items[0].metrics.closed == "yes"' "$f")" "whether it closed"
  assert_eq "true" "$(jq -r '(.items[0].metrics.rootCause | length) > 0' "$f")" "the root cause"
  assert_eq "true" "$(jq -r '(.items[0].metrics.redTest | length) > 0' "$f")" "the red test"
}
# What a child spent lives in its own event stream — the tools it called, the usage each response reported, the
# largest context it reached — and a print-mode child's stream carries the final text and nothing else, so a
# run could name an item's verdict, change, gate and wall time and not one tool call or token (issue #211).
# `run.sh` keeps the stream beside the item's reports and records the sums with the wall time; the table prints
# them. The fixture is a hand-written event stream: no model, no network, and every number below is asserted.
case_run_childUsageIsRecordedPerItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/worker.md tools/loop/prompts/worker-tail.md tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p f row conf prompts
  d=$(scratch); p=$(new_project)
  # The case is about what an item's children spent, not about the bounds: the run **ends** the item's first worker the
  # moment its own reading reaches the profile's checkpoint and continues it in a child of its own (issue #856), so the
  # fixture below — whose compaction stands at 150 000 — would put a third child in the log whenever the wait's
  # once-a-second reading lands while the worker is alive, and two when the worker ended first. That is the
  # `expected '2', got '3'` of issue #1023: green alone, red under the gate's pool. The case therefore records the two
  # context keys in a profile of its own (`LOOP_CONF` is the self-test's seam for it, `tools/loop/run.sh:90`) exactly as
  # the context-bound cases record the bound they enforce: the checkpoint off (`0`, the documented off of both keys),
  # and the stop at its recorded value, which stays above the fixture's reading.
  conf="$d/loop.conf"
  sed -e '/^LOOP_ITEM_CONTEXT_WARN=/d' -e '/^LOOP_ITEM_CONTEXT_MAX=/d' "$LOOP_CONF" > "$conf" ||
    fail "this case could not copy the profile it runs with"
  printf 'LOOP_ITEM_CONTEXT_WARN=0\nLOOP_ITEM_CONTEXT_MAX=200000\n' >> "$conf"
  export LOOP_CONF="$conf"
  cat > "$d/events.jsonl" <<'JSONL'
{"type":"turn_start"}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"bash","durationMs":1200}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"bash","durationMs":800}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"read","durationMs":10}
{"type":"message_update","usage":{"input":1000,"output":100,"cacheRead":500,"cacheWrite":0,"totalTokens":1600,"cost":{"input":0.01,"output":0.002,"cacheRead":0.0005,"cacheWrite":0,"total":0.0125}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"a"}}
{"type":"message_update","usage":{"input":2000,"output":200,"cacheRead":1000,"cacheWrite":0,"totalTokens":3200,"cost":{"input":0.02,"output":0.004,"cacheRead":0.001,"cacheWrite":0,"total":0.025}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"b"}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
{"type":"compaction_end","reason":"threshold","result":{"summary":"the conversation so far","tokensBefore":150000},"aborted":false,"willRetry":false}
JSONL
  # …and the answer itself has to come out of the stream: this child prints no plain text at all, so the item
  # can only close if the adapter read the last assistant message out of `message_end` and printed it. The report is
  # the **gate** report — a gate line and no verdict, which is the shape `tools/loop/prompts/worker.md` now defines for
  # the child that ran the gate (issue #744, review round 1: a fixture whose gate child claimed `closed` never
  # exercised the arm that starts the tail for a real item).
  jq -cn --arg text "$STUB_GATE_REPORT" \
    '{type:"message_end",message:{role:"assistant",content:[{type:"text",text:$text}]}}' >> "$d/events.jsonl"
  # …and the gate's own console, which lives in the child's event stream and not in its answer: that is the file
  # `tail_after_gate` cuts the tail's `{{GATE_OUTPUT}}` from.
  jq -cn '{type:"tool_execution_end",toolCallId:"c5",toolName:"ctx_shell",
           result:{content:[{type:"text",text:"the gate console: the demo case FAILED before the fix"}]}}' \
    >> "$d/events.jsonl"
  # The **tail** child of the same item (issue #744): the gate ends the first child, and this one is a second session,
  # so its stream is its own and starts at the project's baseline instead of carrying the first child's context. Every
  # number below is a sum of the two, or the tail's own — nothing here is the first child's, which is the point.
  cat > "$d/tail-events.jsonl" <<'JSONL'
{"type":"turn_start"}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"read","durationMs":20}
{"type":"message_update","usage":{"input":17056,"output":50,"cacheRead":0,"cacheWrite":0,"totalTokens":17106,"cost":{"input":0.17,"output":0.001,"cacheRead":0,"cacheWrite":0,"total":0.171}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"c"}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  # The tail's verdict is the item's verdict, so the run reads the archive tail's own answer: the archive the first
  # child left is what this child verifies, and `closed` here is a claim it can make because the tree already holds it.
  # The gate line differs from the first child's on purpose, so the item's recorded gate proves whose report the run
  # read (issue #744, review round 1).
  jq -cn --arg text 'LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause
LOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)
LOOP-GATE: tests=1 failures=0 from the first child' \
    '{type:"message_end",message:{role:"assistant",content:[{type:"text",text:$text}]}}' >> "$d/tail-events.jsonl"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  export PI_STUB_EVENTS="$d/events.jsonl" PI_STUB_EVENTS_TAIL="$d/tail-events.jsonl" PI_STUB_REPORT_WORKER=""
  # Two children, so the figures below are the fixture's own and the split's (issue #744): the gate child's stream
  # and the tail child's, summed as one item's spend.
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null || fail "the run failed"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" \
    "the report the adapter printed out of the stream's last assistant message is the one the run read"
  # What the split *is*: the child that ran the gate ends, and a second child — a prompt of its own — is started for
  # the evidence and the archive. The list is the whole assertion: a count is the same fact with the one word a reader
  # needs removed, and `expected '2', got '3'` cannot say *which* child made it three (issue #1023) — where the list
  # names the third one, as `worker-prompt-continuation.md` is named by a run that split its worker at a bound.
  prompts=$(grep '^prompt: ' "$PI_STUB_LOG" | sed -e 's/^prompt: //' | paste -sd' ' -)
  assert_eq "worker-prompt.md worker-tail-prompt.md" "$prompts" \
    "the worker phase is exactly these two children, in that order: the gate child first, then the tail child that is started from its gate line"
  # …and the tail is handed what the split exists to hand it, and nothing it would have to re-derive: the gate line
  # itself, the gate's own output, the change, and the facts the first child established.
  tail_prompt="$p/.pi/issue-loop/items/21/worker-tail-prompt.md"
  [ -f "$tail_prompt" ] || fail "the tail child was started with no prompt"
  assert_contains "$(cat "$tail_prompt")" "LOOP-GATE: tests=1 failures=0 (fixture)" \
    "the tail is handed the gate line the first child reported"
  assert_contains "$(cat "$tail_prompt")" "fix-demo" "and the change it is to archive"
  # …and the extract the prompt names is derived from that same transcript, so the path in the prompt is a file the
  # run wrote rather than one the tail has to go and find.
  assert_contains "$(cat "$tail_prompt")" "worker-tail-report-gate-output.txt" \
    "the prompt names the extract by the path the run wrote it to"
  assert_contains "$(cat "$tail_prompt")" "the fixture has exactly one cause" \
    "and the root cause it names, so the tail re-derives none of it"
  assert_not_contains "$(cat "$tail_prompt")" "{{" "every placeholder in it is substituted"
  gate_output="$p/.pi/issue-loop/items/21/worker-tail-report-gate-output.txt"
  [ -f "$gate_output" ] || fail "no extract of the gate's own output was written for the tail"
  # The extract is the gate child's **tool output**, which is where a gate prints — not its answer, which is the
  # report block. Cut from the wrong file it would carry a `LOOP-GATE:` line and nothing of the gate (issue #744,
  # review round 1: the first version of this case asserted exactly that and could not tell the two apart).
  assert_contains "$(cat "$gate_output")" "the gate console: the demo case FAILED before the fix" \
    "the extract carries what the gate itself printed"
  assert_contains "$(cat "$gate_output")" "LOOP-GATE: tests=1 failures=0 (fixture)" \
    "and the child's closing answer after it, so the gate line is in the file the prompt names"
  assert_eq "2" "$(jq -r '.items[0].metrics.tools.bash' "$f")" "the tool counts are recorded by name"
  assert_eq "2" "$(jq -r '.items[0].metrics.tools.read' "$f")" \
    "every tool the child used has its own count, both children of the item included"
  # The shape the item spent its budget in (issue #757): the calls and the turns are counted, not derived, and
  # both are summed over the item's children exactly as their tokens are.
  assert_eq "5" "$(jq -r '.items[0].metrics.calls' "$f")" \
    "the item's tool calls are counted over both children"
  assert_eq "2" "$(jq -r '.items[0].metrics.turns' "$f")" \
    "beside the turns the ratio is read against"
  # `usage` is the latest cumulative figure of one response, so a turn's spend is its *last* update: summing the
  # two updates of one turn would report 3000 input tokens for a 2000-token response. Across two children the sum
  # is the items's: the gate child's last turn plus the tail child's only turn.
  assert_eq "19056" "$(jq -r '.items[0].metrics.tokens.input' "$f")" \
    "tokens are summed per turn and per child, not per update: 2000 + the tail's 17056"
  assert_eq "250" "$(jq -r '.items[0].metrics.tokens.output' "$f")" "the output tokens of both children"
  assert_eq "1000" "$(jq -r '.items[0].metrics.tokens.cacheRead' "$f")" "and the cache read"
  assert_eq "0.196" "$(jq -r '.items[0].metrics.cost' "$f")" "the cost of the turns"
  # The tail is a **fresh** session: its first turn is charged the project's baseline, not the context the gate child
  # had reached. The item's largest context is a `max` over both children — the gate child's compaction here — so a
  # tail that inherited 150 000 would report it as a turn of its own and raise this figure above the compaction.
  assert_eq "150000" "$(jq -r '.items[0].metrics.context' "$f")" \
    "the largest context is the gate child's compaction, taken as a max over both children and not summed"
  # …and the item's own record names the gate line of the **tail's** report, not the gate child's: that is what
  # proves the run read the second child's answer (issue #744, review round 1 — a run that kept reading
  # `worker-report.md` passed every other assertion in this case).
  assert_contains "$(jq -r '.items[0].metrics.gate' "$f")" "from the first child" \
    "the gate the item records was reported by the tail child"
  row=$(run_report "$p" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "bash=2 ctx_shell=1 read=2" "the row names the tools and their counts"
  assert_contains "$row" "in=19056 out=250 cache=1000" "the tokens the item spent"
  assert_contains "$row" "cost=\$0.196" "and what they cost"
  assert_contains "$row" "| 150000 |" "and the largest context a child reached"

  # An item's spend is the spend of *its* children: the worker's two children and the reviewer append to one file, so
  # the row counts all three rather than the last one to finish.
  local p2 d2
  unset PI_STUB_EVENTS_TAIL
  p2=$(new_project); d2=$(scratch)
  run_one_item "$p2" "$d2" >/dev/null || fail "the reviewed run failed"
  assert_eq "6" "$(jq -r '.items[0].metrics.tools.bash' "$(state_file "$p2")")" \
    "every child of the item is counted, in one number: the gate child, the tail child and the reviewer"
}
# A gate that did not pass is the **tail's** verdict, not the item's own child's (issue #744): the child that ran
# the gate ends at its line, and the tail is the process that reads the result and decides. The outcome block has an
# arm for it, and without that arm the item was recorded with the opposite of what the tail said — "reported success
# but no archived change appears in the run's diff" — dropping the gate's own numbers from the reason a person reads.
case_run_aRedGateIsBlockedByTheTail() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f note out actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The gate child reports its gate line and nothing else; the gate is red. The tree carries the work it did — the
  # change the gate was run against — so the run commits it and the item is blocked rather than closed.
  stub_write "$d" "$STUB_GATE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  # …and the tail is the child that reads the red gate and says so, with the one question a person has to answer.
  printf 'LOOP-VERDICT: blocked\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-GATE: tests=1 failures=2 (the gate)\nLOOP-DECISION: fix the failing case, or abandon the item | recommended: fix it\n' \
    > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_TAIL
  f=$(state_file "$p")
  assert_eq "2" "$(grep -c '^invocation' "$PI_STUB_LOG" || true)" "the gate child and the tail child ran"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "a red gate blocks the item"
  note=$(jq -r '.items[0].note' "$f")
  # The reason quotes the tail's own finding: the gate's numbers are what the next attempt needs, and the arm that
  # would have fired without one names the absence of an archive instead — the opposite of what the tail reported.
  assert_contains "$note" "the item's verdict is blocked" "the reason is the tail's verdict, not the missing archive"
  assert_contains "$note" "tests=1 failures=2" "and carries the gate's own numbers"
  assert_not_contains "$note" "no archived change appears" "and never claims the tail reported success"
  # The tally is the item's own record, not only the sentence a person reads in its reason (issue #813): every arm of
  # the outcome block passes the field the block computed, and a blocked item is the arm the gate most often ends in.
  assert_eq 'tests=1 failures=2 (the gate)' "$(jq -r '.items[0].metrics.gate' "$f")" \
    "the gate tally the tail read, not the emptiness of a field nobody wrote"
  # …and the report reads that field as its predicate, so a recorded tally is a gate the caller is not asked to re-run.
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "no gate is re-run for an item whose record carries its tally"
  # The verdict is the tail's own report, which the run keeps.
  [ -f "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] || fail "the tail child's report was not kept"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-tail-report.md")" "LOOP-VERDICT: blocked" \
    "the tail child is the process that reported the item's verdict"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "nothing is closed"
  assert_contains "$(cat "$d/gh.log")" "agent/needs-decision" "and the item is escalated with the question"
}
# A close over a gate that did not pass is the closing child's judgement, and the run carries it into the record
# (issue #811). Before the field existed the clause lived in the child's prose alone: the item read `result: done`
# with `errors=1` in its tally, nothing said a red was waived, and the report counted it exactly as a green gate. The
# two halves here are the two the fix decides — a waiver closes the item and reaches the record beside the tally, and
# the same red tally without one is blocked **before** the branch is merged and the item closed on the tracker.
case_run_aCloseOverARedGateIsWaivedOrBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d d2 p p2 f f2 out clause suite d3 p3 f3 d4 p4 f4
  clause='the failing class never initialises its SSL context on the mobile flavour, and this diff touches no network path'
  suite='MapManagerSourceSwitchPlanTest#aSwitchThatKeepsTheTargetsBasemapKeepsItRegistered'
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The item's child closes over a red tally — the shape #806, #759 and #799 closed in — and names the clause and the
  # suite it waived it for.
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=2 errors=0 (mobile)\nLOOP-GATE-WAIVED: %s\nLOOP-GATE-WAIVED-SUITE: %s\n' \
    "$clause" "$suite" > "$d/worker-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the waived close is the item's own verdict"
  assert_eq 'tests=880 failures=2 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$f")" \
    "the tally the child reported stays the tally, red counts and all"
  assert_eq "$clause" "$(jq -r '.items[0].metrics.gateWaived' "$f")" \
    "and the clause travels from the child's report into the record"
  assert_eq "$suite" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$f")" "beside the suite it names"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "a recorded waiver closes the item"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "waived: 1 of 1 closed items ($suite ×1)" \
    "and the report counts it, so a red and a green gate no longer print the same verdict alone"
  # The same red tally with no clause: the item takes the blocked path every other refusal takes, and the tracker is
  # never told it closed.
  p2=$(new_project); d2=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d2"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=2 errors=0 (mobile)\n' \
    > "$d2/worker-report.txt"
  out=$(run_loop "$p2" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f2=$(state_file "$p2")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" \
    "a close over a red tally that records no waiver is not a close"
  assert_contains "$(jq -r '.items[0].note' "$f2")" "records no waiver" \
    "and its reason names the line that would have recorded it"
  assert_eq 'tests=880 failures=2 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$f2")" \
    "the tally is still the record's, so the report orders no re-run of a gate that ran"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and nothing is closed on the tracker"
  # The reverse input, and the one the run has to answer itself (issue #811): a clause written beside a tally that
  # *passed*. `state.sh done` refuses it, and the refusal lands after the tracker was told the item closed, so the run
  # drops both fields and the green close stands — the item has a record, and it records no waiver.
  p3=$(new_project); d3=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d3"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=0 errors=0 (mobile)\nLOOP-GATE-WAIVED: %s\nLOOP-GATE-WAIVED-SUITE: %s\n' \
    "$clause" "$suite" > "$d3/worker-report.txt"
  out=$(run_loop "$p3" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f3=$(state_file "$p3")
  assert_eq "done" "$(jq -r '.items[0].result' "$f3")" \
    "a clause written beside a passing tally does not fail the write the tracker's close already earned"
  assert_eq 'tests=880 failures=0 errors=0 (mobile)' "$(jq -r '.items[0].metrics.gate' "$f3")" \
    "the green tally stays the record's"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaived' "$f3")" "and no clause is recorded on a gate that passed"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$f3")" "nor a suite beside it"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and the green close closes the item"
  # The other input the closed arm refuses: a suite that names a waiver's clause when there is no clause. It is
  # dropped for the same reason and in the same place, so the green close has a record and records no waiver.
  p4=$(new_project); d4=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d4"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=880 failures=0 errors=0 (mobile)\nLOOP-GATE-WAIVED-SUITE: %s\n' \
    "$suite" > "$d4/worker-report.txt"
  out=$(run_loop "$p4" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f4=$(state_file "$p4")
  assert_eq "done" "$(jq -r '.items[0].result' "$f4")" \
    "a suite with no clause to name does not fail the close it has no waiver for"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaivedSuite' "$f4")" "and no suite survives beside an empty clause"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and this close reaches the tracker too"
}
case_run_aRedGateIsAttributedToTheTreeThatFailsIt() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/loop/gate.sh tools/gate-attribute.sh tools/loop/loop.conf tools/tooling.json tools/pi-child-events.sh
  # A red gate is the item's only verdict, and the record it left could not say whether the case it named was the
  # delta's or the base's (issue #853). Three runs, one per answer the field can carry, and the base tree the
  # second one pays for is the only one of the three that is asked to exist.
  local d p f out d2 p2 f2 d3 p3 f3 marker marker2 log tally
  tally='tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s)'
  # The log a red gate writes beside its tallies — the one file `tools/gate-attribute.sh` reads, and the one
  # `tools/loop/gate.sh` now writes. Its failing case is the case every run below is attributed from.
  log='gate: tools/demo-selftest.sh
Demo#fails-at-base| the case failed
FAIL Demo#fails-at-base
gate: tools/demo-selftest.sh — 7s
LOOP-GATE: tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s) — failing: tools/demo-selftest.sh'
  # ── the delta's own red: the item's red test names the case, so no base tree is paid for it ──────────────────
  d=$(scratch); p=$(new_project)
  marker="$d/second-look"
  # The base commit carries the case the log names, so a base tree *could* answer — the run is asserted not to ask.
  # The case records the tree it ran in, because since issue #861 it is run a second time in the item's own worktree:
  # what the assertion below holds is that no *detached* tree was paid for it.
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *fails-at-base) printf "%%s\\n" "$PWD" >> %s; exit 1 ;; esac\ndone\nexit 0\n' \
    "$marker" > "$p/tools/demo-selftest.sh"
  chmod +x "$p/tools/demo-selftest.sh"
  git -C "$p" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#fails-at-base| the case failed' 'FAIL Demo#fails-at-base' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#fails-at-base fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#fails-at-base fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "delta" "$(jq -r '.items[0].metrics.gateAttribution' "$f")" \
    "the case the item's own red test names is the delta's, measured from the gate's log"
  assert_eq "$tally" "$(jq -r '.items[0].metrics.gate' "$f")" "and the tally's own prose is not rewritten by the field"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "a red gate still blocks the item"
  [ -e "$marker" ] || fail "the case the item's own red test names was never run a second time in the item's own worktree"
  assert_contains "$(sed -n '$p' "$marker")" "/.pi/worktrees/loop" \
    "the second look is in the tree the item's work already warmed"
  assert_eq "0" "$(git -C "$p" worktree list | grep -c 'loop-attribute' || true)" \
    "and no base tree was paid for a case the item's own red test already names"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "and nothing is closed on the tracker"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "attributed: 1 of 1 items recorded which tree fails the case their gate named (delta ×1)" \
    "so the report counts the answer instead of printing every red gate as the same verdict"
  # ── a case the change did not write, whose rerun fails at the run's base commit: a pre-existing red ───────────
  d2=$(scratch); p2=$(new_project)
  marker2="$d2/base-tree-ran"
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *fails-at-base) : > %s; exit 1 ;; esac\ndone\nexit 0\n' \
    "$marker2" > "$p2/tools/demo-selftest.sh"
  chmod +x "$p2/tools/demo-selftest.sh"
  git -C "$p2" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p2" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#fails-at-base| the case failed' 'FAIL Demo#fails-at-base' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d2/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d2/gate-report.txt"
  out=$(run_loop "$p2" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f2=$(state_file "$p2")
  assert_eq "base" "$(jq -r '.items[0].metrics.gateAttribution' "$f2")" \
    "a case that the base commit fails too is recorded as a pre-existing red"
  [ -e "$marker2" ] || fail "the base tree was never asked for the case the record says it fails"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" \
    "and the item blocks as it did before: the answer is readability, not a verdict on a gate that did not pass"
  assert_eq "0" "$(git -C "$p2" worktree list | grep -c 'loop-attribute' || true)" "the base tree is removed again"
  # ── a red gate whose log the run cannot read: unattributable, and the item blocks as it did before ───────────
  d3=$(scratch); p3=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d3"
  printf 'LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d3/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWrites fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d3/gate-report.txt"
  out=$(run_loop "$p3" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f3=$(state_file "$p3")
  assert_eq "unattributable" "$(jq -r '.items[0].metrics.gateAttribution' "$f3")" \
    "a red gate whose log the run cannot read says so rather than failing the item twice"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f3")" "and that item blocks exactly as it did before"
}
# A red gate is attributed by one rerun, and one rerun cannot tell a case the delta broke from a case that flaked once
# (issue #861). The state "passes on both sides, at another time" had no field: the run of 2026-11-11T11:37:08Z recorded
# `worktree#keepsSourcesNotBuildOutput` as #849's single failure, blocked the item on it, and the case passed at HEAD and
# at #849's own gate head. The second look is the item's own worktree — the tree its work already warmed, which a fresh
# detached tree is not — and the two halves here are the two answers it can give.
case_run_aFlakedCaseIsOffTheBlockedPath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/gate-attribute.sh tools/tooling.json tools/pi-child-events.sh
  local d p f out d2 p2 f2 marker marker2 tally
  tally='tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s)'
  # The gate log `tools/gate-attribute.sh` derives the case and the rerun command from: one failing case, which the
  # item's own `LOOP-RED-TEST` line does not name, so the run pays a detached tree at its base for it.
  log='gate: tools/demo-selftest.sh
Demo#aCaseTheChangeWrites| the case failed
FAIL Demo#aCaseTheChangeWrites
gate: tools/demo-selftest.sh — 7s
LOOP-GATE: tests=2 failures=1 errors=0 (tools/demo-selftest.sh 7s) — failing: tools/demo-selftest.sh'
  report_open='LOOP-VERDICT: closed
LOOP-CHANGE: fix-demo
LOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWritesTheDeltaDoesNotWrite fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n'
  # ── the case passes on the second look in the item's own worktree: a flake, and the item is not blocked ───────
  d=$(scratch); p=$(new_project)
  marker="$d/second-look"
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *aCaseTheChangeWrites) printf "%%s\\n" "$PWD" >> %s; exit 0 ;; esac\ndone\nexit 0\n' \
    "$marker" > "$p/tools/demo-selftest.sh"
  chmod +x "$p/tools/demo-selftest.sh"
  git -C "$p" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#aCaseTheChangeWrites| the case failed' 'FAIL Demo#aCaseTheChangeWrites' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf "$report_open" "$tally" > "$d/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWritesTheDeltaDoesNotWrite fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  assert_eq "flaked" "$(jq -r '.items[0].metrics.gateAttribution' "$f")" \
    "a case that passes when it is run once more in the item's own worktree is recorded as a flake"
  assert_contains "$(sed -n '$p' "$marker")" "/.pi/worktrees/loop" \
    "and the second look is that worktree, not a fresh tree the item's work never warmed"
  assert_eq "$tally" "$(jq -r '.items[0].metrics.gate' "$f")" "the tally's own prose is not rewritten by the field"
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" \
    "so the item is off the blocked path a single base run put it on: the red reproduced nowhere"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateWaived' "$f")" \
    "and the answer stands in the waiver's place, so no clause is written beside it"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "attributed: 1 of 1 items recorded which tree fails the case their gate named (flaked ×1)" \
    "and the report counts the answer the record carries"
  # ── the same red, whose case fails again on that second look: the delta's, and the item blocks ────────────────
  d2=$(scratch); p2=$(new_project)
  marker2="$d2/second-look"
  # The change's own file is what the item's work put in the warm tree, and the detached base tree has none of it, so
  # one case fails in the tree the gate ran in and passes at the base — the shape a single base run reads as the
  # delta's and the second look tells apart from a flake.
  printf '#!/usr/bin/env bash\nfor a in "$@"; do\n  case "$a" in *aCaseTheChangeWrites) printf "%%s\\n" "$PWD" >> %s; [ -e demo-fix.txt ] && exit 1; exit 0 ;; esac\ndone\nexit 0\n' \
    "$marker2" > "$p2/tools/demo-selftest.sh"
  chmod +x "$p2/tools/demo-selftest.sh"
  git -C "$p2" add tools/demo-selftest.sh >/dev/null 2>&1 \
    && git -C "$p2" commit -qm 'the case the gate log names' >/dev/null 2>&1 \
    || fail "could not commit the base's case"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d2" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "printf '%s\\n' 'gate: tools/demo-selftest.sh' 'Demo#aCaseTheChangeWrites| the case failed' 'FAIL Demo#aCaseTheChangeWrites' 'gate: tools/demo-selftest.sh — 7s' 'LOOP-GATE: $tally — failing: tools/demo-selftest.sh' > app/build/test-results/loop-gate/gate.log"
  printf "$report_open" "$tally" > "$d2/worker-report.txt"
  printf 'LOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#aCaseTheChangeWritesTheDeltaDoesNotWrite fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: %s\n' \
    "$tally" > "$d2/gate-report.txt"
  out=$(run_loop "$p2" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed: $out"
  f2=$(state_file "$p2")
  assert_eq "delta" "$(jq -r '.items[0].metrics.gateAttribution' "$f2")" \
    "a case that fails again when it is run once more is the delta's"
  assert_contains "$(sed -n '$p' "$marker2")" "/.pi/worktrees/loop" \
    "and that second look was taken in the item's own worktree too"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f2")" "so that item takes the blocked path a red gate took before"
  assert_eq "0" "$(git -C "$p2" worktree list | grep -c 'loop-attribute' || true)" "the base tree is removed again"
}
# The round that reads the diff before the gate is a round the run read and paid for, and the item's record says so
# (issue #813). `run.sh` seeded its verdict from the pre-gate *refusal* alone, so an item whose round answered and
# refused nothing, and which then blocked on its gate, recorded `reviewVerdict: "off"` and `reviewRounds: 0` beside the
# round's own spend in `metrics.roles.reviewer` — and `report.sh` printed it as an item whose rounds never ended in a
# verdict, and as never reviewed.
case_run_aBlockedItemRecordsTheRoundThatReadIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  printf 'LOOP-VERDICT: blocked\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-GATE: tests=1 failures=2 (the gate)\nLOOP-DECISION: fix the failing case, or abandon the item | recommended: fix it\n' \
    > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_TAIL
  f=$(state_file "$p")
  assert_eq "1" "$(grep -c '^prompt: reviewer-pre-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the round before the gate is the one this case is about"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item is recorded blocked on its gate"
  assert_eq "PASS" "$(jq -r '.items[0].metrics.reviewVerdict' "$f")" \
    "the verdict of the round that read the diff, not the off of a round nobody read"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and its count"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "1/1 first rounds passed" \
    "the report counts the round that read the diff as one that passed"
  assert_not_contains "$out" "no round of this run ended in a verdict" \
    "and does not print the item as a round this run read and never decided"
}
# A project whose agent command writes plain text — no event stream at all — must keep working exactly as it
# did: nothing about the run may depend on the stream. The item is worked, recorded and reported, and the three
# new columns say `-` rather than a zero nobody measured.
case_run_plainTextChildStillReports() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf f row
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's|^LOOP_AGENT_CMD=.*|LOOP_AGENT_CMD="pi --print"|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "a plain-text agent command could not run an item"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item completed"
  [ ! -e "$p/.pi/issue-loop/items/21/events.jsonl" ] || fail "an event file appeared for a child that writes none"
  row=$(run_report "$p" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "| - | - | - | done |" "tools, tokens and context are -, not zero"
}
case_run_commitsWithoutAnAmbientIdentity() {
  # files: tools/issues/tests/fixtures/login.txt tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  # A container or a CI runner has no `user.name`/`user.email` anywhere: git then refuses every commit, and
  # the run would block on its own commit (measured 2026-10-18, issue #167). The throwaway repository's local
  # identity is removed as well, so the case is the runner's environment and not the developer's.
  local d p login work author base_before
  d=$(scratch); p=$(new_project)
  git -C "$p" config --unset user.name >/dev/null 2>&1 || true
  git -C "$p" config --unset user.email >/dev/null 2>&1 || true
  printf '[init]\n\tdefaultBranch = main\n' > "$d/nohome.gitconfig"
  mkdir -p "$d/nohome"
  export GIT_CONFIG_GLOBAL="$d/nohome.gitconfig" GIT_CONFIG_SYSTEM=/dev/null HOME="$d/nohome"

  base_before=$(git -C "$p" rev-parse main)
  run_one_item "$p" "$d" >/dev/null || fail "a machine without an ambient git identity could not run an item"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item completed"

  # The two commits carry the run's own identity: the login the gate preflight resolved (the stub `gh` answers
  # it), as that login's noreply address.
  login=$(tr -d '\n' < "$LOOP_ISSUE_FIXTURES/login.txt")
  # The commits are counted from the base the run started on, not from the base branch: the run merges the
  # item's branch before it closes the item and removes that branch, so `main` is the item's own head by the
  # time this is read (#229). The review round's own two commits (#262) sit beside the fix and its archive and
  # carry the same identity, which is why the work commits are counted by their subject and the author check
  # reads every commit the run made, the round's included.
  work=$(git -C "$p" log --format=%s "$base_before..main" 2>/dev/null | grep -c '^fix: ' || true)
  [ "$work" -eq 2 ] || fail "the run did not commit the fix and its archive (fix commits since the run's base: $work)"
  author=$(git -C "$p" log --format='%an <%ae>' "$base_before..main" | sort -u)
  assert_eq "$login <$login@users.noreply.github.com>" "$author" "every commit, the review round's included, is attributed to the run's identity"
}
case_run_emptyQueueIsNotAFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "an empty queue is not a failure"
  assert_contains "$out" "nothing eligible" "the report says so"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created for an empty queue"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"

  out=$(run_loop "$p" --items 0 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "an item budget of zero is not a failure"
  assert_contains "$out" "nothing eligible" "and it says the same thing"
}
case_run_reviewerWriteInvalidatesTheRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in reviewer*) printf "the reviewer wrote\n" >> demo-fix.txt ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a reviewer that wrote cannot have been the reviewer"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "working tree changed" "the round is discarded with a reason"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a discarded round"
}
case_run_reviewReadOnlyOffOnlyForDiagnosis() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in reviewer*) printf "the reviewer wrote\n" >> demo-fix.txt ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on --review-read-only off >/dev/null 2>&1 ||
    fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "with the switch off the round is accepted"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "and the item closes"
}
# The reviewer reads the change, not the evidence archive (#204): item #126's round-3 diff was 435 KB and
# 9 935 changed lines, of which 9 364 (94.3 %) were archived gate HTML and XML, against 112 lines of Kotlin.
# So the round's diff excludes the evidence trees by *directory*, which leaves a text file outside one in the
# diff where an extension filter would have dropped it, and the prompt names the exclusion so the reviewer
# reads neither the absence nor a missing artefact.
case_run_reviewDiffExcludesTheEvidenceArchive() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p diff prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The worker leaves a code change, a text note a reviewer must read that is *not* under an evidence tree, and a
  # gate report whose absence from the diff is what this case asserts.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in
  worker*)
    printf "val fixed = 1\n" > Demo.kt
    printf "a note the reviewer has to read\n" > notes-for-the-reviewer.txt
    { i=0; while [ "$i" -lt 300 ]; do printf "<tr><td>gate row %s</td></tr>\n" "$i"; i=$((i+1)); done; } \
      > openspec/changes/archive/2026-01-01-fix-demo/evidence/gate-report.html
    ;;
esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ||
    fail "the run itself failed"
  diff="$p/.pi/issue-loop/items/21/review-1.diff"
  [ -f "$diff" ] || fail "the review round was handed no diff"
  # the change is all there — including the file an extension filter would have removed
  assert_contains "$(cat "$diff")" "Demo.kt" "the diff carries the change's code"
  assert_contains "$(cat "$diff")" "val fixed = 1" "with its hunk"
  assert_contains "$(cat "$diff")" "notes-for-the-reviewer.txt" \
    "and a text file outside an evidence tree, which an extension filter would have dropped"
  # …and none of the generated output is
  assert_not_contains "$(cat "$diff")" "gate-report.html" \
    "the generated gate report is not part of the review's reading surface"
  assert_not_contains "$(cat "$diff")" "gate row 0" "nor any of its content"
  # …and the reviewer is pointed at the evidence by path instead
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  assert_contains "$(cat "$prompt")" "$p/.pi/issue-loop/items/21" \
    "the prompt points at the evidence directory the change cites"
  assert_contains "$(cat "$prompt")" "**/evidence/**" "and names the exclusion its diff was built with"
}
# A gate record that names no tree cannot be attributed (issue #819): the run hands the reviewer a diff, and the one
# question item 3 asks — is this a real execution *for this change*? — is answered by comparing two identities. So the
# diff carries the tree it was written from, and the reviewer's contract says where it is and what it is compared with.
# Measured 2026-10-22: a change archived with a gate the corrected tree never ran, and nothing in the tree that could
# say so (`openspec/changes/archive/2026-10-22-fix-staging-leftover-discovered-as-map/tasks.md` §5.6, whose
# `evidence/gate/` XMLs are stamped 12:23–12:26 against the round-2 runs at 12:42–12:43).
case_run_aReviewDiffNamesTheTreeItWasWrittenFrom() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/ tools/pi-child-events.sh tools/tooling.json
  local d p diff identity prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # One committed change, so the round is handed a diff at all: the worker's own report is the one the run reads.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in
  worker*)
    printf "val fixed = 1\n" > Demo.kt
    ;;
esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ||
    fail "the run itself failed"
  diff="$p/.pi/issue-loop/items/21/review-1.diff"
  [ -f "$diff" ] || fail "the review round was handed no diff"
  identity="$diff.identity"
  [ -f "$identity" ] || fail "the diff under review was handed no tree identity"
  # The head is the commit the diff was written on, which is not the tree's HEAD by the time the run ends: the run's
  # own archive commit follows the write. What must hold is that it names a commit this tree knows, with a digest of
  # the change beside it.
  identity_head=$(sed -n 's/^head=\([0-9a-f][0-9a-f]*\) diff=.*/\1/p' "$identity")
  identity_diff=$(sed -n 's/^.*diff=\([0-9a-f][0-9a-f]*\)$/\1/p' "$identity")
  [ -n "$identity_head" ] && [ -n "$identity_diff" ] || \
    fail "the identity carries a commit and a digest of the change: $(cat "$identity")"
  git -C "$p/.pi/worktrees/loop" cat-file -e "$identity_head^{commit}" 2>/dev/null || \
    fail "the commit it names is one this tree knows: $identity_head"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  assert_contains "$(cat "$prompt")" "review-1.diff.identity" \
    "the reviewer is told where the diff's own tree is recorded"
  assert_contains "$(cat "$prompt")" "LOOP-GATE-TREE:" \
    "and the line in the gate's record it is compared against"
  assert_contains "$(cat "$prompt")" "is not this diff's gated a tree this" \
    "with a mismatch stated to be a gate over a tree the round is not reading"
}
case_run_engineNamesNoProjectFact() {
  # files: tools/check-portability.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local hits sbxdir newpath d p
  hits=$(grep -rn 'pi --print' "$LOOP_ENGINE"/*.sh 2>/dev/null || true)
  [ -z "$hits" ] || fail "a script names the agent command instead of reading it: $hits"
  hits=$(grep -rn 'openspec-apply-change\|build-app\|run-tests\|revert-check\|gradlew\|adb\|emulator\|sbx' \
    "$LOOP_ENGINE"/*.sh "$LOOP_ENGINE/prompts/" 2>/dev/null || true)
  [ -z "$hits" ] || fail "a phase or a prompt names a project fact of its own: $hits"
  assert_contains "$(cat "$LOOP_ENGINE/loop.conf")" "LOOP_AGENT_CMD" "the configuration is where those facts live"
  # the module build directories a kept worktree loses are this project's paths too, so they are recorded
  # there as well — `tools/check-portability.sh` reads the list as a value no engine may name (issue #210)
  assert_contains "$(cat "$LOOP_ENGINE/loop.conf")" "LOOP_WORKTREE_SCRATCH_PATHS" \
    "the build directories the loop removes are recorded, not named by a phase"

  # and the run does not need a sandbox tool: the same run with `sbx` off PATH
  d=$(scratch); p=$(new_project)
  sbxdir=$(command -v sbx 2>/dev/null || true)
  newpath="$PATH"
  if [ -n "$sbxdir" ]; then
    newpath=$(printf '%s' "$PATH" | tr ':' '\n' | grep -vxF "$(dirname "$sbxdir")" | paste -sd: -)
  fi
  PATH="$newpath" run_one_item "$p" "$d" >/dev/null || fail "the run needs something the sandbox would provide"
  return 0
}
# A rotation of a stream the records alone outgrew replaces the oldest turns instead of dropping them (issue #971).
# The `turn_end` record is the unit every spend figure of the loop is counted in — `report.sh`'s turns, calls and
# per-role tokens, `loop-spend.py`'s duplicate reads, the item digests — so a stream that lost one printed a lower
# bound as a measurement: measured on the run started 2026-11-18T22:18:25Z, 9 of 11 streams rotated and dropped
# 70.7 MiB, and no figure of that run could be priced from the stream alone. The fix is one record per turn carrying
# what is counted and not the payload it was counted from, so this case reads the three figures off the rotated
# stream and off the stream the child wrote, and they have to be the same three.
case_run_aRotatedStreamKeepsEveryTurn() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f pristine pturns rturns pcalls rcalls ptokens rtokens
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  # 40 turns of ~2 kB each: the records alone outgrow a 4 096 B bound after the delta pass, which is the pass this
  # case is about, and every turn calls one tool so a lost turn is a lost call as well as a lost turn.
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  printf '{"type":"message_update","usage":{"input":%s,"output":1,"cacheRead":0,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$i" "$pad" "$pad"
  printf '{"type":"tool_execution_start","toolCallId":"c%s","toolName":"ctx_read"}\n' "$i"
  printf '{"type":"tool_execution_end","toolCallId":"c%s","toolName":"ctx_read","durationMs":5}\n' "$i"
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[{"type":"thinking","thinking":"%s%s"},{"type":"toolCall","id":"c%s","name":"ctx_read","arguments":{"path":"a"}}]}}\n' "$((i * 1000))" "$pad" "$pad" "$i"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  pristine="$d/pristine.jsonl"
  bash "$emitter" </dev/null > "$pristine"
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=4096 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  [ "$(grep -c '"summarised":true' "$f" || true)" -gt 0 ] ||
    fail "the records alone outgrew the bound and the prefix was not summarised"
  pturns=$(jq -s '[.[] | select(.type == "turn_end")] | length' "$pristine")
  rturns=$(jq -s '[.[] | select(.type == "turn_end")] | length' "$f")
  pcalls=$(jq -s '[.[] | select(.type == "turn_end") | (.message.content // []) | map(select(.type == "toolCall")) | length] | add // 0' "$pristine")
  rcalls=$(jq -s '[.[] | select(.type == "turn_end") | (.message.content // []) | map(select(.type == "toolCall")) | length] | add // 0' "$f")
  ptokens=$(jq -s '[.[] | select(.type == "turn_end") | (.message.usage.input // 0)] | add // 0' "$pristine")
  rtokens=$(jq -s '[.[] | select(.type == "turn_end") | (.message.usage.input // 0)] | add // 0' "$f")
  assert_eq "40" "$rturns" "a rotated stream still carries one record per turn"
  assert_eq "$pturns" "$rturns" \
    "the turns read off the rotated stream equal the ones the stream the child wrote carried"
  assert_eq "$pcalls" "$rcalls" "and its calls, the tool call each turn's content names"
  assert_eq "$ptokens" "$rtokens" "and its tokens, so no figure of the item is a lower bound"
  # …and a summarised turn says what it did rather than only that it is short: the names of the tools it called and
  # their count are what a reader prices a turn's shape by, and a record without them answers a turn's existence.
  assert_eq "1" "$(jq -r 'select(.summarised == true) | .tool_calls' "$f" 2>/dev/null | head -n 1)" \
    "a summarised turn keeps the number of tools it called"
  assert_eq "ctx_read" "$(jq -r 'select(.summarised == true) | .tools[0]' "$f" 2>/dev/null | head -n 1)" \
    "and their names"
  return 0
}
# The rotation record states both sides of the pass (issue #971). A record that said only how many bytes it removed
# left the report with a byte figure and the words "lower bound"; with the turns summarised beside the turns kept,
# the same reader can say "1 697 of 2 900 turns summarised" and correct the figure. So the record carries the pair,
# the state carries it to the item's metrics, and the report's truncation line prints it.
case_run_theRotationNamesTheTurnsItSummarised() {
  # files: tools/pi-child-events.sh tools/loop/state.sh tools/loop/report.sh tools/tooling.json
  local d p prompt emitter f record summarised kept line
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[{"type":"thinking","thinking":"%s%s"}]}}\n' "$i" "$pad" "$pad"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=4096 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  record=$(head -n 1 "$f")
  assert_eq "stream_rotation" "$(printf '%s\n' "$record" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  summarised=$(printf '%s\n' "$record" | jq -r '.turns_summarised // "absent"' 2>/dev/null)
  kept=$(printf '%s\n' "$record" | jq -r '.turns_kept // "absent"' 2>/dev/null)
  { [ "$summarised" != "absent" ] && [ "$kept" != "absent" ]; } ||
    fail "the rotation record names no pair: turns_summarised=$summarised turns_kept=$kept"
  [ "$summarised" -gt 0 ] || fail "the rotation summarised no turn: the record says $summarised"
  [ "$kept" -gt 0 ] || fail "the rotation kept no turn: the record says $kept"
  assert_eq "40" "$(( summarised + kept ))" \
    "the two counts are the turns the stream held: every turn is on one side of the pass"
  assert_eq "0" "$(printf '%s\n' "$record" | jq -r '.dropped_turn_ends // 0' 2>/dev/null)" \
    "and no turn is counted as dropped beside them, the field the older readers still add"
  [ "$(printf '%s\n' "$record" | jq -r '.dropped_bytes // 0' 2>/dev/null)" -gt 0 ] ||
    fail "the record states no bytes beside the pair: $(printf '%s\n' "$record")"
  # The pair reaches the line the run is read by: the state records it beside the spend it qualifies, and the
  # report prints both halves rather than the words "lower bound" a byte figure alone leaves it with.
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$f" >/dev/null
  assert_eq "$summarised" \
    "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.turnsSummarised' "$(state_file "$p")")" \
    "the state carries the turns the rotation summarised beside the spend they are missing from"
  assert_eq "$kept" \
    "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.turnsKept' "$(state_file "$p")")" \
    "and the ones it kept"
  line=$(run_report "$p" | grep '^  truncated:' || true)
  [ -n "$line" ] || fail "the report printed no truncation line"
  assert_contains "$line" "$summarised of 40 turns summarised" \
    "the truncation line prints the turns summarised against the turns the stream held"
  assert_contains "$line" "$kept kept in full" "and the turns it kept"
  return 0
}
# The stop conditions are the run's only self-limits (`state.sh next`: item cap, deadline, empty queue, two
# consecutive blocked items, the remaining-time floor) and `next` names the one that fired on stdout. The run
# used to capture that line and drop it, so the report's counters were the whole account of a run that ended
# for a reason nothing recorded (#184). The assertion is that the three readers agree: the run's own output,
# the state file, and the report printed afterwards.
case_run_stopReasonIsPrintedAndReported() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f run_part stop_line recorded
  d=$(scratch); p=$(new_project)
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # The run's own line, not the report's: the report is printed by the run's end and carries the same text, so
  # a case that grepped the whole output would pass with the run saying nothing at all (mutation 16.2 hid
  # behind exactly that until the two were separated).
  run_part=$(printf '%s\n' "$out" | sed '/\*\*agent-issue-loop/,$d')
  stop_line=$(printf '%s\n' "$run_part" | grep '^stop: ' | head -1 || true)
  [ -n "$stop_line" ] || fail "the run never names the condition that ended it: $run_part"
  recorded=$(jq -r '.run.stop.reason // ""' "$f")
  [ -n "$recorded" ] || fail "the state records no stop reason"
  assert_eq "stop: $recorded" "$stop_line" "the printed line and the recorded reason are one condition"
  out=$(run_report "$p")
  assert_contains "$out" "stop: $recorded" "the report repeats it, so its counters and its end agree"
}
# A base that moved under the run stops it **with a reason**: the alternative is an exit that records nothing, and
# then the report reads "ended without recording a reason" while its counters belong to a run nobody can name
# (#184). Measured 2026-10-20 on a live run whose base advanced while it worked.
case_run_staleBaseStopsTheRunWithItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out f base tip reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario six)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'git -C "$LOOP_CHILD_ROOT" commit -q --allow-empty -m "advance main"'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1)
  f=$(state_file "$p")
  assert_contains "$out" "base moved" "the refusal is printed"
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the item that was in flight is recorded"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "the base moved" "and the reason is recorded, so the report can name why the run ended"
  # What the run knows, it names, and what it does not know, it does not assert: both commits are on the record
  # (`check_base` printed both), and the reason adds no claim about *when* the base moved — a run opened from a
  # feature branch was told `main` had advanced "while this run was open" although it had advanced before the
  # run began (issue #301).
  base=$(run_state "$p" get run.base)
  tip=$(git -C "$p" rev-parse main)
  assert_contains "$reason" "${base:0:12}" "the recorded reason names the base the run recorded"
  assert_contains "$reason" "${tip:0:12}" "and the commit the base branch stands at"
  assert_not_contains "$reason" "while this run was open" "it asserts nothing about when the base moved"
  return 0
}
