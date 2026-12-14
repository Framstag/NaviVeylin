#!/usr/bin/env bash
# The cases of group `run`, chunk 6 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#childUsageIsRecordedPerItem'
  printf '%s\n' 'run#aRedGateIsBlockedByTheTail'
  printf '%s\n' 'run#aBlockedItemRecordsTheRoundThatReadIt'
  printf '%s\n' 'run#aCloseOverARedGateIsWaivedOrBlocked'
  printf '%s\n' 'run#aRedGateIsAttributedToTheTreeThatFailsIt'
  printf '%s\n' 'run#aFlakedCaseIsOffTheBlockedPath'
  printf '%s\n' 'run#plainTextChildStillReports'
  printf '%s\n' 'run#emptyQueueIsNotAFailure'
  printf '%s\n' 'run#stopReasonIsPrintedAndReported'
  printf '%s\n' 'run#staleBaseStopsTheRunWithItsReason'
  printf '%s\n' 'run#awaitingDecisionIsNotEscalatedAgain'
  printf '%s\n' 'run#commitsWithoutAnAmbientIdentity'
  printf '%s\n' 'run#reviewerWriteInvalidatesTheRound'
  printf '%s\n' 'run#reviewReadOnlyOffOnlyForDiagnosis'
  printf '%s\n' 'run#reviewDiffExcludesTheEvidenceArchive'
  printf '%s\n' 'run#aReviewDiffNamesTheTreeItWasWrittenFrom'
  printf '%s\n' 'run#engineNamesNoProjectFact'
  printf '%s\n' 'run#aRotatedStreamKeepsEveryTurn'
  printf '%s\n' 'run#theRotationNamesTheTurnsItSummarised'
  printf '%s\n' 'run#interruptedRunEndsTheChildItStarted'
  printf '%s\n' 'run#childPastItsTurnBoundIsCut'
  printf '%s\n' 'run#childPastItsCheckBoundIsCut'
  printf '%s\n' 'run#aChildCheckSkipsTheGatesOwnSuite'
  printf '%s\n' 'run#aFocusedCaseIsStillAChildCheck'
}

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
case_run_awaitingDecisionIsNotEscalatedAgain() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 10 2>&1)
  assert_contains "$out" "nothing eligible" "a backlog awaiting decisions produces no work"
  log=$(cat "$GH_STUB_RECORD")
  for issue in 41 42 43; do
    assert_eq "0" "$(printf '%s\n' "$log" | grep -c "issue comment $issue " || true)" \
      "no second escalation comment is posted on #$issue"
    assert_eq "0" "$(printf '%s\n' "$log" | grep -c "issue edit $issue " || true)" \
      "nor a label write on #$issue, which already carries its decision"
  done
  # #44 is a hold nobody escalated, and a hold is not a decision (#193): it is left alone, so no escalation
  # comment and no label write happens for it either — the case's own point is that nothing is written twice,
  # and a boilerplate escalation written once was the defect rather than the guard.
  assert_eq "0" "$(printf '%s\n' "$log" | grep -c 'issue comment 44 ' || true)" \
    "the bare hold is not escalated (#44)"
  assert_eq "0" "$(printf '%s\n' "$log" | grep -c 'issue edit 44 ' || true)" \
    "and it carries no label write either (#44)"
  assert_eq "held" "$(jq -r '.excluded[] | select(.issue == 44) | .verdict' "$(state_file "$p")")" \
    "the run records it as held, which the report prints"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  assert_eq "0" "$(jq -r '.items | length' "$(state_file "$p")")" "and nothing is recorded as worked"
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
  # `--no-merges` because the landing's own commit is the forge's (issue #1351): the host merges the request, and this
  # case is about the identity the *run* commits with.
  author=$(git -C "$p" log --no-merges --format='%an <%ae>' "$base_before..main" | sort -u)
  assert_eq "$login <$login@users.noreply.github.com>" "$author" "every commit, the review round's included, is attributed to the run's identity"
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
case_run_interruptedRunEndsTheChildItStarted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status child alive
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  export LOOP_CONF="$conf"
  stub_success "$d"
  # The child names the process the run started for it: the stub `pi`, which is this action's parent.
  printf 'printf "%%s\\n" "$PPID" > %s\n' "'$d/child.pid'" >> "$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started, so there is no child to end"
  fi
  # The case holds the fifo's writer side, so releasing a child never blocks and never leaves a writer behind.
  exec 8<> "$fifo"
  child=""
  for i in $(seq 1 100); do [ -f "$d/child.pid" ] && { child=$(cat "$d/child.pid"); break; }; sleep 0.1; done
  if [ -z "$child" ]; then
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the child never named the process the run started"
  fi
  kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
  wait "$pid"; status=$?
  assert_eq "143" "$status" "a run ended by TERM reports the signal it took"
  # The signal went to the whole group, so the subshell this case waited for is gone while the run's own trap is still
  # finishing — and the record this case reads is the trap's last work. The lock is released after the run's stop and
  # the item's record are written, so a lock that is gone is the run's end having happened, not a sleep long enough.
  for i in $(seq 1 100); do [ -d "$p/.pi/issue-loop/lock" ] || break; sleep 0.1; done
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "SIGTERM" \
    "the run records the signal that ended it as its own stop, not only the item it was working (issue #755)"
  # The child is checked while it is still blocked on the fifo: releasing it first would end it here, and a child
  # this case ended is no evidence about the run.
  for i in $(seq 1 50); do kill -0 "$child" 2>/dev/null || break; sleep 0.1; done
  alive=0
  kill -0 "$child" 2>/dev/null && alive=1
  if [ "$alive" -eq 1 ]; then
    # Still blocked on the fifo: release it so it can leave on its own, then make sure it is gone. Writing to the
    # fifo is what a reader there makes safe — with the reader gone this case would take SIGPIPE instead.
    printf 'go\n' >&8 2>/dev/null || true
    kill -9 "$child" 2>/dev/null
  fi
  exec 8>&-
  [ "$alive" -eq 0 ] || fail "the run ended but the child it started (pid $child) is still running — an interrupted run must end its child"
}
case_run_childPastItsTurnBoundIsCut() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock keeps its recorded default, so the only bound this case can reach is the worker's own turn one: a
  # case that shortened both would pass on a tree that ended the child for time and never counted a turn.
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" || fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not shorten the worker's turn bound in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own stream, in the shape the adapter keeps: one `turn_end` line per turn, appended to the item's
  # event file the run exported. The stub prints `PI_STUB_EVENTS` only after it has been released, so a stream that
  # has to exist *while* the child runs is written by its action — the same file, the same lines.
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
  # The child blocks on the fifo and is never released: without the turn bound the run is still waiting on it long
  # after the case's own bound, which is what makes this case red on the tree before the fix.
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
    fail "the run was still waiting after 60 s on a child that had taken 3 turns past a recorded bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:3" "the run's header names the worker's turn bound it enforces"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the cut"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the turn bound ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_WORKER for the worker role)" \
    "the transcript says which bound ended the child, in the child's own words"
  assert_contains "$(cat "$report")" "after 3 turn(s)" "and the count it reached, read from the child's own stream"
  assert_not_contains "$(cat "$report")" "the child exceeded" \
    "the wall clock took no part in it — the recorded one still had 45 min to run"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "cut" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "and its verdict is the cut too, which is what the run's own report counts"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "turn bound of 3 turns" \
    "and the reason on the item carries the count, not only the exit status"
  # …and the cut says *why* it is no question (issues #786, #790): the mechanism is `bound`, so `next` never reads it
  # as a refusal, no decision label is written for it, and the record itself says what became of the attempt.
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "the cut records the run's own bound as its mechanism"
  # A worker of the item's own ended at the turn bound its role records is the item's size rather than a phase left
  # mid-flight (issue #1039): the note says the item is held, and the hold is the shaping verdict's, not a retry-or-
  # abandon question — so the next run does not start it from the base and spend the same bound again.
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "held as too-wide" \
    "and says the item is held for a person to reshape, not left for the next run"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for an item the run's own bound ended"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--add-label agent/needs-shaping" \
    "the shaping label is written in place of a decision, because the finding is the item's size"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "and the one comment is the hold's own statement, not the retry-or-abandon question"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a child the run ended"
  # The report reads the item off its result alone (issue #790): it is on the run's own bound line and not in the
  # block tally, so no later reader needs the mechanism's vocabulary to tell work from a refusal.
  out=$(run_report "$p")
  assert_contains "$out" "blocked 0 · cut 1" "the report counts the item as a cut and not as a block"
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "and names it on the line the run's own bound owns"
  return 0
}
case_run_childPastItsCheckBoundIsCut() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/tests/fixtures/pi tools/loop/tests/loop-mutations.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  # The wall clock and the worker's turn bound keep their recorded defaults, so the only bound this case can reach is
  # the check one: a case that shortened them too would pass on a tree that ended the child for time or for turns.
  sed -e 's/^LOOP_CHILD_CHECKS_MAX=.*/LOOP_CHILD_CHECKS_MAX=2/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small check bound"
  grep -qx 'LOOP_CHILD_CHECKS_MAX=2' "$conf" ||
    fail "this case could not shorten the child's check bound in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The calls, in the shape the adapter keeps them: a `toolCall` block inside the turn it was made in, with the command
  # it ran. `sed -n 1,60p tools/loop/gate.sh` and `git show HEAD:tools/loop/gate.sh` read the gate's file and start
  # nothing; the two after them run a program the gate's own map names, each narrowed to one case — the suite run by
  # hand spends no check of this bound (issue #937), so a tree that counted it would read three where these two stand.
  fixture="$d/events.jsonl"
  printf '%s\n' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"m1","name":"bash","arguments":{"command":"sed -n 1,60p tools/loop/gate.sh"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"m2","name":"bash","arguments":{"command":"git show HEAD:tools/loop/gate.sh"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c1","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --case run#childStartsInTheProjectRoot"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c2","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach"}}]}}' \
    > "$fixture"
  action="$d/check-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
EOF
  export PI_STUB_ACTION="$action"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  # The child blocks on the fifo and is never released: without the check bound the run is still waiting on it long
  # after the case's own bound, which is what makes this case red on the tree before the fix.
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started"
  # The case holds the fifo's writer side for its whole life, so a child that is released never blocks and never finds
  # a writer behind it. 60 s is the case's own margin on a host that need not be free (issue #308).
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 60 s on a child that had run 2 checks past a recorded bound of 2"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  assert_contains "$out" "child-checks-max=2" "the run's header names the check bound it enforces"
  assert_contains "$out" "exit 124" "with the wall clock's own status, so the run's 'exited N' path records the cut"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the check bound ended"
  assert_contains "$(cat "$report")" "check bound of 2 checks (LOOP_CHILD_CHECKS_MAX)" \
    "the transcript names the bound that ended it"
  assert_contains "$(cat "$report")" "after 2 check(s)" \
    "and counts the two checks the child ran, not the two calls that only read the gate's file"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the bound that ended it is kept beside the result"
  return 0
}
case_run_aChildCheckSkipsTheGatesOwnSuite() {
  # files: tools/loop/ tools/loop/loop.conf
  local d f got
  d=$(scratch)
  f="$d/events.jsonl"
  # The forms a child writes: the suite its delta owes, the mutation check it runs after a fix, the build's own test
  # task, and one of them chained behind a `date` as the prompts' recipes write it. None of the four narrows the
  # programme, so every one of them is the gate's work under another name.
  printf '%s\n' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s1","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --from-git main"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s2","name":"bash","arguments":{"command":"bash tools/loop/tests/loop-mutations.sh --check"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s3","name":"bash","arguments":{"command":"./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"s4","name":"bash","arguments":{"command":"date -u +%Y-%m-%dT%H:%M:%SZ && bash tools/loop/tests/loop-selftest.sh --from-git main"}}]}}' \
    > "$f"
  got=$(child_check_calls "$f" 0)
  assert_eq "0 4" "$got" \
    "a child that ran the gate's whole suite by hand spends no check of the bound (issue #937): it read '$got'"
  # …and the second reading over the same lines, so the case is about the rule and not about one pass over the file.
  got=$(child_check_calls "$f" 4)
  assert_eq "0 4" "$got" "and a stream whose lines were already read adds none of them again: it read '$got'"
  return 0
}
case_run_aFocusedCaseIsStillAChildCheck() {
  # files: tools/loop/ tools/loop/loop.conf
  local d f got
  d=$(scratch)
  f="$d/events.jsonl"
  # The two shapes §2a hands a child: one case of the loop's suite (`--case`), and one Gradle test class
  # (`--tests`). Both narrow the programme, so both stay checks.
  printf '%s\n' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"f1","name":"bash","arguments":{"command":"tools/loop/tests/loop-selftest.sh --case run#childStartsInTheProjectRoot"}}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"f2","name":"bash","arguments":{"command":"./gradlew test --tests net.example.Foo"}}]}}' \
    > "$f"
  got=$(child_check_calls "$f" 0)
  assert_eq "2 2" "$got" \
    "a child's focused cases are still the checks its bound counts (issue #937): it read '$got'"
  return 0
}
