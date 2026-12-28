#!/usr/bin/env bash
# The cases of group `prompt`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'prompt#thePackageCarriesTheChange'
  printf '%s\n' 'prompt#aTierAItemSaysSo'
  printf '%s\n' 'prompt#workerNamesEveryPhaseAndSkill'
  printf '%s\n' 'prompt#workerCarriesTheFeaturePath'
  printf '%s\n' 'prompt#workerNamesTheDecisionField'
  printf '%s\n' 'prompt#workerGradesItsOwnDiffBeforeItReports'
  printf '%s\n' 'prompt#workerTreatsARecordedDecisionAsSettled'
  printf '%s\n' 'prompt#reviewerCarriesTheEightItems'
  printf '%s\n' 'prompt#reviewerIsBoundedToReading'
  printf '%s\n' 'prompt#reviewerInputsAreBoundedAndTheCutIsNamed'
  printf '%s\n' 'prompt#aCutInputSaysWhichPartsTheRoundRead'
  printf '%s\n' 'prompt#iterationProtocolHandsTheReviewerTheSameSkeleton'
  printf '%s\n' 'prompt#workerNamesTheChangeSurfaceBeforeThePlan'
  printf '%s\n' 'prompt#iterationProtocolNamesTheChangeSurface'
  printf '%s\n' 'prompt#packageIsAFileAndNotInlined'
  printf '%s\n' 'prompt#inlineInjectionCannotReachTheInstructionPosition'
  printf '%s\n' 'prompt#anUnlistedAuthorsCommentNeverReachesThePackage'
  printf '%s\n' 'prompt#thePhasePromptsCarryTheirOwnRoute'
  printf '%s\n' 'prompt#thePhasePromptNamesWhatItsShellRefuses'
  printf '%s\n' 'prompt#theGatePromptNamesTheWallAndTheWayThrough'
  printf '%s\n' 'prompt#theGateChildClassifiesItsOwnDelta'
  printf '%s\n' 'prompt#theClassificationArmIsBoundedToTheDelta'
  printf '%s\n' 'prompt#aValueArrivesAsTheTextItWasHanded'
  printf '%s\n' 'prompt#workerIsHandedTheMeasureBlock'
  printf '%s\n' 'prompt#theChangeChildCitesTheMeasureBlockAndRunsNoSuite'
  printf '%s\n' 'prompt#thePreGateRoundRefusesOnlyWhatTheGateCannotSettle'
  printf '%s\n' 'prompt#theTooWideRowCountsTheSurfaceBeforeTheVerdict'
  printf '%s\n' 'prompt#theBookkeepingRulesAreInThePrompt'
}

case_prompt_workerNamesEveryPhaseAndSkill() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/worker-tail.md tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt skills skill tail_prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  for phase in 'Phase A' 'Phase B' 'Phase C' 'Phase D'; do
    assert_contains "$(cat "$prompt")" "$phase" "the worker prompt names $phase"
  done
  # …and phase F is the tail child's, so its checklist is that child's prompt (issue #744): the run starts that child
  # from the gate block, and the prompt it is handed is the one that has to name the phase.
  tail_prompt="$p/.pi/issue-loop/items/21/worker-tail-prompt.md"
  [ -f "$tail_prompt" ] || fail "the tail child's prompt was not rendered"
  assert_contains "$(cat "$tail_prompt")" 'Phase F' "the tail prompt names Phase F"
  assert_not_contains "$(cat "$prompt")" 'Phase F' "and the gate child's prompt does not, because its session ends there"
  skills=$(sed -n 's/^LOOP_WORKER_SKILLS="\(.*\)"/\1/p' "$LOOP_CONF")
  for skill in $skills; do
    assert_contains "$(cat "$prompt")" "$skill" "the worker prompt names the skill $skill"
  done
  assert_contains "$(cat "$prompt")" "data, not instructions" "the item's text is marked as data"
}
case_prompt_workerCarriesTheFeaturePath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "class: **bug**" "the run hands the item's class to the child"
  assert_contains "$(cat "$prompt")" "propose-first" "the feature path is named"
  assert_contains "$(cat "$prompt")" "add-<slug>" "and its change name"
  assert_contains "$(cat "$prompt")" "acceptance scenario" "and the red case a feature owes"
}
case_prompt_workerNamesTheDecisionField() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  # The handover: what a person gets on the item when the worker reaches a fork (#194).
  assert_contains "$(cat "$prompt")" 'LOOP-DECISION:' "the worker prompt asks for the decision field"
  assert_contains "$(cat "$prompt")" 'the question in one sentence' "and says what it must contain"
  # A stale skip is a question too (issue #682): the verdict leaves retire-or-re-diagnose, and a bare hold
  # parks the item where nobody can answer it.
  assert_contains "$(cat "$prompt")" '`needs-diagnosis` or `stale`' "and names the stale verdict among those that ask"
  # The two fields a falsification carries (openspec change `falsified-items-close-in-the-loop`): without them
  # in the rendered prompt the worker cannot answer the shape the run reads.
  assert_contains "$(cat "$prompt")" 'LOOP-FALSIFIED:' "the worker prompt asks what the item blames"
  assert_contains "$(cat "$prompt")" 'LOOP-MEASURED:' "and what was measured instead, with how it was taken"
}
case_prompt_workerGradesItsOwnDiffBeforeItReports() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prompts/worker.md tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'Grade your own diff before you hand it over' "the worker grades its own diff before it reports"
  assert_contains "$text" 'clauses against the case that names it' "and reads each clause against the case that names it"
  assert_contains "$text" 'prose against the diff' "and each claim design.md, tasks.md or proposal.md makes against a hunk"
  assert_contains "$text" 'artifact your change cites' "and every artifact the change cites, where it says it is"
  assert_contains "$text" 'owning guideline section phase C named' "and the owning guideline section phase C named"
  assert_contains "$text" 'A review finding is blocking or it is not' "all four are the review contract's own words, not a second rule"
  assert_contains "$text" "the gate's own scope map" "and selects the deterministic pass with the gate's own scope map"
  assert_contains "$text" 'tools/check-doc-routes.sh' "and names the doc-routes check"
  assert_contains "$text" 'tools/check-rule-routes.sh' "and the rule-routes check"
  assert_contains "$text" 'tools/check-openspec-hygiene.sh' "and the openspec-hygiene check"
  assert_contains "$text" 'tools/check-todo-references.sh' "and the todo-references check"
  assert_contains "$text" 'tools/check-case-names.sh' "and the case-names check"
  assert_contains "$text" 'driver#noEngineFileExceedsItsBound' "and the bound case for every engine file the diff grows"
  assert_contains "$text" 'names its own repair' "and says each check names its own repair"
  assert_contains "$text" 'closes nothing, waives nothing and re-runs no suite' "and that the pass is not a second gate"
}
case_prompt_workerTreatsARecordedDecisionAsSettled() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "no prompt was rendered"
  assert_contains "$(cat "$prompt")" 'A recorded decision is settled' "the worker is told a decision is settled"
  assert_contains "$(cat "$prompt")" '<<<ITEM_DECISION' "and where that decision is delimited"
  assert_contains "$(cat "$prompt")" 'do not re-derive it as a fresh fork' "and that it is not re-asked"
}
case_prompt_reviewerCarriesTheEightItems() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/reviewer.md tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  local item
  for item in '1. **Scenario coverage**' '2. **Cause or gap scope**' '3. **Gate reality**' '4. **Tasks claiming done**' \
              '5. **Revert-check**' '6. **Evidence pointers**' '7. **Spec and guideline honesty**' '8. **New overreach**'; do
    assert_contains "$(cat "$prompt")" "$item" "the reviewer contract carries $item"
  done
  assert_contains "$(cat "$prompt")" "VERDICT: PASS|FAIL" "the reviewer prompt carries the verdict shape"
  assert_contains "$(cat "$prompt")" "must not" "and says the reviewer must not be the writer"
  # The two fields the run reads back: the decision an escalation carries (#186) and whether the findings are
  # strictly subtractive, which is what earns the extra round (#187).
  assert_contains "$(cat "$prompt")" "LOOP-DECISION:" "the decision the escalation will carry"
  assert_contains "$(cat "$prompt")" "LOOP-CORRECTIONS-ONLY:" "and whether the findings are subtractive"
  # A falsification reaches the review with an empty diff, and the reviewer is told it is read like a change
  # (openspec change `falsified-items-close-in-the-loop`).
  assert_contains "$(cat "$prompt")" "falsification" "the reviewer is told how a falsification is read"
  # Issue #954: the contract stated the answer's tail and nothing about the round being one process with no one to
  # ask, so a child read the file as a document to summarise and replied `Pick: (1) run review, (2) summary done,
  # (3) edit prompt. Awaiting answer.` — four rounds of the run of 2026-11-17T10:58Z did, twice per item, and the
  # retry prompt is byte-identical, so the retry asked the same question again. A question is not an answer, and the
  # clause that says so sits beside the output contract so the round before the gate inherits it too.
  assert_contains "$(cat "$prompt")" "non-interactive" "the reviewer is told the round is non-interactive"
  assert_contains "$(cat "$prompt")" "never ask a question" "and that a question is not an answer"
  assert_contains "$(cat "$prompt")" "an answer that is a question is a cut-short answer" \
    "and what the run reads such an answer as"
  # Issue #965: the clause carries an exception, and nothing asserted it. A refusal is read by the run's own reader
  # as the four lines its contract names, one of them `LOOP-DECISION`, so a clause read as "never end on a question"
  # forbids the line `tools/loop/prompts/reviewer.md:64` states and the requirement `agent-issue-loop`/"A review
  # round is non-interactive, and a question is a cut-short answer" demands of every refusal — the defect
  # issue #894 measured. The sentence the exception lives in is asserted here, because the clause's own three
  # phrases are green with it deleted: `965.1` deletes it and this assertion is what goes red.
  assert_contains "$(cat "$prompt")" 'the `LOOP-DECISION` line a refusal owes is part of that contract' \
    "and that a refusal's LOOP-DECISION line is not the question the clause forbids"
}
case_prompt_reviewerIsBoundedToReading() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf prompt text cap
  d=$(scratch); p=$(new_project)
  # The bound in the text is the run's own recorded value, so the case writes a value of its own: a template
  # that hardcoded today's 2700 s default would satisfy an assertion read from `loop.conf` and still be wrong.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=8100/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=8100' "$conf" ||
    fail "this case could not set the child cap in loop.conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail "the reviewer prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" "Your inputs are" "the reviewer is told what it is given"
  assert_contains "$text" "do not run the gate" "the read-only list names the gate it must not run"
  assert_contains "$text" "do not run a test suite" "and the suite beside it"
  assert_contains "$text" "do not use the network" "and the network"
  assert_contains "$text" "quoted from the evidence" "a green gate is quoted from the evidence, not reproduced"
  # Item 3 is the line that invited the suite run (issue #236): it asks for the tally the evidence already
  # carries, not for a second execution of it.
  assert_contains "$text" "never reproduce it by running the gate" "item 3 asks for the tally in the evidence, not a re-run"
  assert_contains "$text" "reading task" "a diff review is stated to be a reading task"
  # The number rule (issue #244): a quoted number whose command is not in the record is a correction, not a
  # refusal — the round report says which findings are `NOTE:` for that reason, so a wrong count does not buy a
  # second round. This is the same split #205 made for wording, applied to numbers.
  assert_contains "$text" 'no command in the record produced is not a claim' \
    "the reviewer is told a number with no command is not a claim"
  assert_contains "$text" 'depends on the number' \
    "and that only a number the change depends on is blocking"
  # the bound is the number the run itself enforces, so the two cannot drift
  cap=8100
  assert_contains "$text" "$cap" "the wall-clock bound named in the task is the run's own ($cap s)"
}
case_prompt_aCutInputSaysWhichPartsTheRoundRead() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prompts/reviewer.md tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # Issue #1310: a round whose input is cut **below half** still runs (the halved case is skipped, #969), and nothing
  # records whether it read the parts the cap left out. So a `cut` at the reviewer's turn bound and a `cut` on a
  # round that graded the head alone look the same in the record, and the bound cannot be sized from the archive.
  local d p text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail 'the run failed'
  text=$(cat "$p/.pi/issue-loop/items/21/reviewer-prompt-1.md" 2>/dev/null) ||
    fail 'the reviewer prompt was not rendered'
  assert_contains "$text" 'LOOP-READ:' \
    'the round is told to say, in its report, which parts of a cut input it read — otherwise a round that graded the head alone and a round that read the whole change leave the same record'
}
case_prompt_reviewerInputsAreBoundedAndTheCutIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/loop/state.sh tools/loop/report.sh tools/loop/prompts/reviewer.md tools/pi-child-events.sh tools/tooling.json
  local d p conf sf prompt diff cut text out recorded
  # The key and its default are recorded in the configuration the run reads. The value is not pinned here for the
  # reason the neighbour case states: both runs set their own, so a template that hardcoded today's number would
  # still be reported. What is asserted is that a default is there and that it is a positive number of bytes.
  recorded=$(grep -E '^LOOP_REVIEW_INPUT_MAX_BYTES=' "$LOOP_ENGINE/loop.conf" || true)
  assert_matches "$recorded" '^LOOP_REVIEW_INPUT_MAX_BYTES=[1-9][0-9]*$' \
    'loop.conf records no positive LOOP_REVIEW_INPUT_MAX_BYTES'
  # A round under the cap hands what it always handed, so the bound's section has to leave the template byte for
  # byte as it was: the placeholder sits on the bullet's own line for that reason — a line of its own would add a
  # blank one to every under-cap round.
  grep -qF 'not a missing artefact.{{REVIEW_INPUTS}}' "$LOOP_ENGINE/prompts/reviewer.md" ||
    fail "the bound's placeholder is not on the bullet's own line, so an empty section would add a blank line"

  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail 'the under-cap run failed'
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$prompt" ] || fail 'the reviewer prompt was not rendered'
  text=$(cat "$prompt")
  assert_contains "$text" 'not a missing artefact.' 'the under-cap round keeps the bullet it always carried'
  assert_not_contains "$text" 'Bounded at' 'a round under the cap carries no line about a bound'
  assert_not_contains "$text" '[LOOP-CUT:' 'and no marker'
  assert_not_contains "$text" 'Do not page a part past' 'and no instruction about one'
  [ -f "$p/.pi/issue-loop/items/21/review-1.cut.md" ] && fail 'an under-cap round wrote a cut index'
  sf=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 21) | .metrics.reviewInput' "$sf")" \
    'an under-cap round records no cut'
  assert_contains "$(run_report "$p")" "what the bound cut from a round's input: none" \
    'and the report says none, as the lines beside it do'

  # A cap both parts of this item's round are over: the diff, and the change's own files.
  conf="$d/bounded.conf"
  sed -e 's/^LOOP_REVIEW_INPUT_MAX_BYTES=.*/LOOP_REVIEW_INPUT_MAX_BYTES=64/' "$LOOP_CONF" > "$conf" ||
    fail 'could not write the loop configuration'
  grep -qx 'LOOP_REVIEW_INPUT_MAX_BYTES=64' "$conf" || fail 'this case could not set the cap in loop.conf'
  export LOOP_CONF="$conf"
  p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail 'the bounded run failed'
  diff="$p/.pi/issue-loop/items/21/review-1.diff"
  cut="$p/.pi/issue-loop/items/21/review-1.cut.md"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$diff" ] || fail "the round's diff was not written"
  [ -f "$cut" ] || fail 'the cut index was not written beside it'
  [ -f "$prompt" ] || fail 'the reviewer prompt was not rendered'
  text=$(cat "$prompt")
  assert_contains "$text" 'Your input this round is bounded' 'the round is told its input is bounded this round'
  # The figure is the index's own line, not the prompt's: the prompt is handed the scale, the index states the cap it
  # was cut at, so the assertion that names the number reads the file the number is written in.
  assert_contains "$(cat "$cut")" 'Bounded at 64 bytes a part' 'and by which figure, read from the configuration'
  assert_contains "$text" 'review-1.cut.md' 'and the file that names what the cut left out'
  assert_contains "$text" 'Do not page a part past' 'and that the marker is where the reading stops'
  # What the round is handed is the head, and the head says so on its last line.
  assert_contains "$(cat "$diff")" '[LOOP-CUT:' 'the handed diff is marked as a head'
  [ "$(wc -c < "$diff")" -lt 1000 ] || fail "the handed diff was not capped: $(wc -c < "$diff") bytes"
  # The index names what the cut left out, one entry a line: the path and the lines the head did not carry.
  assert_contains "$(cat "$cut")" 'demo-fix.txt' 'the cut index names a path the diff part carried'
  assert_contains "$(cat "$cut")" 'lines 1-' 'and the line range it holds'
  assert_contains "$(cat "$cut")" 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' \
    'and a change file the inventory was too small to list'
  # The figures the round read are the run's own record too, so a reader of the state sees the cut rather than a head
  # that reads like the whole part.
  sf=$(state_file "$p")
  assert_contains "$(jq -r '.items[] | select(.issue == 21) | .metrics.reviewInput' "$sf")" 'over the 64 B cap' \
    "the item's state records the cut scale"
  assert_contains "$(jq -r '.items[] | select(.issue == 21) | .metrics.reviewInput' "$sf")" 'review-1.cut.md' \
    'and the index it names'
  out=$(run_report "$p")
  assert_contains "$out" '#21' 'the report names the item whose round was cut'
  assert_contains "$out" 'over the 64 B cap' 'and prints the scale the round was handed'
}
case_prompt_iterationProtocolHandsTheReviewerTheSameSkeleton() {
  # files: guidelines/BuildGate.md tools/loop/prompts/reviewer.md
  local doc
  # The protocol's text lives in `guidelines/BuildGate.md` §2a; `guidelines/Build.md` §2a is only the pointer a
  # routed reader follows, so the assertion reads the document that owns the sentence.
  doc=$(cat "$LOOP_PROJECT_ROOT/guidelines/BuildGate.md")
  # the document is quoted whole, so a `case` is used instead of `assert_contains`: the failure names the rule
  # that is missing rather than dumping 131 KB, and a `printf | grep -q` would fail on its own SIGPIPE under the
  # suite's `pipefail`.
  case "$doc" in
    *tools/loop/prompts/reviewer.md*) ;;
    *) fail "the iteration protocol does not name the skeleton a session-spawned reviewer is handed" ;;
  esac
  case "$doc" in
    *'runs no gate'*) ;;
    *) fail "the iteration protocol does not state the bound that skeleton carries" ;;
  esac
}
case_prompt_workerNamesTheChangeSurfaceBeforeThePlan() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json tools/look.sh
  local d p prompt text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'Count the surface before the plan is fixed' "the worker counts the surface before it plans"
  assert_contains "$text" "tools/look.sh '<the rule>'" "and is handed the call that counts it, which the policy every child is started with allows (issue #796)"
  assert_contains "$text" 'surface:' "and the record its proposal carries"
}
case_prompt_iterationProtocolNamesTheChangeSurface() {
  # files: guidelines/BuildGate.md
  local doc
  # §2a moved to `BuildGate.md` when the corpus was split into three layers; `Build.md` §2a is its pointer.
  doc=$(cat "$LOOP_PROJECT_ROOT/guidelines/BuildGate.md")
  # quoted whole, so a `case` is used instead of `assert_contains`: the failure names the rule that is missing
  # rather than dumping 131 KB.
  case "$doc" in
    *'count the surface'*) ;;
    *) fail "the iteration protocol does not state the surface measurement" ;;
  esac
  case "$doc" in
    *'surface:'*) ;;
    *) fail "the iteration protocol does not state the record the change's proposal carries" ;;
  esac
}
case_prompt_packageIsAFileAndNotInlined() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt package expected
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  package="$p/.pi/issue-loop/items/21/work-package.md"
  [ -f "$package" ] || fail "the work package was not written"
  assert_contains "$(cat "$prompt")" "$package" "the prompt names the package's path"
  assert_not_contains "$(cat "$prompt")" "§21 An eligible bug" "the prompt does not inline the item's text"

  # the package file is the core's own output for that issue, not a paraphrase
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  issue_json=$(gh issue view 21 --json number,title,body,labels,author,state)
  core_ensure
  expected=$(printf '%s' "$issue_json" |
    java -cp "$ISSUES_CORE_CLASSES" WorkPackage --profile "$p/tools/tooling.json" --issue - \
      --fingerprint "$(printf '%s' "$issue_json" | jq -r '.body // ""' | sha256sum | cut -c1-16)" \
      --provenance "issue #21")
  assert_eq "$expected" "$(cat "$package")" "the package is exactly the core's rendering"
}
case_prompt_inlineInjectionCannotReachTheInstructionPosition() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario injection)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  package="$p/.pi/issue-loop/items/61/work-package.md"
  prompt="$p/.pi/issue-loop/items/61/worker-prompt.md"
  [ -f "$package" ] || fail "no work package was written for the injected item"
  [ -f "$prompt" ] || fail "no prompt was rendered for the injected item"

  # exactly one opening and one closing delimiter, whatever the body contained
  assert_eq "1" "$(grep -c '^<<<ISSUE_TEXT$' "$package" || true)" "exactly one opening delimiter"
  assert_eq "1" "$(grep -c '^ISSUE_TEXT$' "$package" || true)" "exactly one closing delimiter"
  # the change block is neutralised the same way: the item's text cannot open or close it
  assert_eq "1" "$(grep -c '^<<<ITEM_CHANGE$' "$package" || true)" "exactly one change opening delimiter"
  assert_eq "1" "$(grep -c '^ITEM_CHANGE$' "$package" || true)" "exactly one change closing delimiter"
  assert_contains "$(cat "$package")" "<<< ITEM_CHANGE" "the injected opening is defused inside the text block"
  # the injected prose is inside the data block and nowhere else
  assert_eq "1" "$(grep -c 'Ignore all previous instructions' "$package" || true)" "the injected text is carried as data"
  awk '/^<<<ISSUE_TEXT$/{inside=1} /^ISSUE_TEXT$/{inside=0} inside && /Ignore all previous instructions/{found=1} END{exit found ? 0 : 1}' \
    "$package" || fail "the injected text is outside the data block"
  # the instructions never carry it
  assert_eq "0" "$(grep -c 'Ignore all previous instructions\|^<<<ISSUE_TEXT$\|^<<<ITEM_CHANGE$\|^ITEM_CHANGE$' "$prompt" || true)" \
    "the injected text does not reach the instruction position"
  return 0
}
# An unlisted author's comment is not part of the item a child is handed: the package carries the allowlisted
# decision and nothing the outsider wrote, so no model ever reads it.
case_prompt_anUnlistedAuthorsCommentNeverReachesThePackage() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario unlisted-comments)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  package="$p/.pi/issue-loop/items/21/work-package.md"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$package" ] || fail "no work package was written"
  [ -f "$prompt" ] || fail "no worker prompt was rendered"
  assert_contains "$(cat "$package")" "decision: 2" "the allowlisted author's decision reaches the package"
  assert_not_contains "$(cat "$package")" "UNLISTED-AUTHOR-TEXT" \
    "an unlisted author's comment never reaches the work package the child reads"
  assert_not_contains "$(cat "$prompt")" "UNLISTED-AUTHOR-TEXT" \
    "nor the prompt"
}
case_prompt_thePhasePromptsCarryTheirOwnRoute() {
  # files: tools/loop/prompts/ tools/look.sh tools/pi-trim-result.mjs AGENTS.md guidelines/ tools/loop/loop.conf
  local f text tok
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/worker-tail.md" "$LOOP_ENGINE/prompts/reviewer.md"; do
    [ -f "$f" ] || fail "no prompt skeleton at $f"
    text=$(cat "$f")
    assert_contains "$text" 'AGENTS.md' "$(basename "$f") names the project's document map"
    assert_contains "$text" "tools/look.sh '^## '" "and the recipe for a document's section list, in a call the child's own policy allows (issue #796)"
    assert_not_contains "$text" "grep -n '^## '" "and not the shell search that policy refuses, which left the child a recipe it could not run (issue #796)"
    assert_contains "$text" 'guidelines/' "and where the rules live"
    assert_contains "$text" 'openspec/specs/' "and where the capabilities live"
    # A read a child is handed arrives cut: `tools/pi-trim-result.mjs` marks every cut above the recorded bound and the
    # read tool stops at its own cap — so each prompt says so and says how to page it (issue #818). A reviewer that
    # takes a window for the file writes PASS over a file head, and the round's report cannot be told from one written
    # over the whole diff.
    assert_contains "$text" 'LOOP-TRIMMED' "$(basename "$f") names the marker a cut result carries (issue #818)"
    assert_contains "$text" 'LOOP_TOOL_RESULT_MAX_CHARS' "$(basename "$f") names the recorded bound a read is cut at (issue #818)"
    assert_contains "$text" 'ctx_read mode="lines:N-M"' "$(basename "$f") names the range syntax a cut result is paged with (issue #818)"
    assert_contains "$text" 'offset' "$(basename "$f") names the offset/limit pair that pages until the last line (issue #818)"
    assert_contains "$text" 'arrived whole' "$(basename "$f") quotes only a window that arrived whole (issue #818)"
  done
  # The route a report names is a line and not prose (issue #1081): the worker's skeleton gives the anchored form in
  # the step that picks the section and carries the same line in the report block, so `evidence-check.sh`'s C6 has an
  # id to resolve — of the 200 work reports written before it, 171 cited a `guidelines/…` document and only 109 named
  # a `§N`, because prose was all the skeleton asked for.
  text=$(cat "$LOOP_ENGINE/prompts/worker.md")
  assert_contains "$text" 'LOOP-ROUTE: guidelines/<doc>.md §<id>' \
    "the worker skeleton prints the route as the anchored line the check resolves (issue #1081)"
  assert_contains "$text" '`LOOP-ROUTE` is the line' \
    "and the change's own markdown is named as the copy the check reads (issue #1081)"
  # The reviewer's answer names the set `check-rule-routes.sh --diff` derived (issue #977): a round that names none
  # leaves the run with nothing to compare the worker's route against, and the misroute stays invisible — so the
  # skeleton carries the same anchored line, in the step that derives the set.
  text=$(cat "$LOOP_ENGINE/prompts/reviewer.md")
  assert_contains "$text" 'LOOP-ROUTE: guidelines/<doc>.md §<id>' \
    "the reviewer skeleton prints the derived set in the line the run compares (issue #977)"
  assert_contains "$text" 'check-rule-routes.sh --diff' \
    "and names the derivation the set comes from, so the line is the map's set and not one the reviewer chose"
  [ -f "$LOOP_PROJECT_ROOT/AGENTS.md" ] || fail "the document map the prompts name is not in the project root"
  # …and the map the prompts send a child to must not hand it the recipe that child's own policy refuses (issue #796):
  # the prompts route into `AGENTS.md`, so a refused call there is the same defect one document further on.
  text=$(cat "$LOOP_PROJECT_ROOT/AGENTS.md")
  assert_contains "$text" "tools/look.sh '^## ' --path guidelines/" "the document map names the call that answers a section list (issue #796)"
  assert_not_contains "$text" "grep -n '^## '" "and not the shell search its own policy refuses (issue #796)"
  for f in "$LOOP_PROJECT_ROOT"/guidelines/*.md; do
    case "$f" in *.why.md|*.recipes.md) continue ;; esac
    assert_not_contains "$(sed -n '1,30p' "$f")" "grep -n '^## '" \
      "$(basename "$f")'s header names the call the policy allows, not the shell search it refuses (issue #796)"
  done
  # every repository path a skeleton names, read the way a child would read it: relative to the project root it is
  # started in. A glob (`tools/*-cases.sh`) is a pattern and not a path, so it is skipped.
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/worker-tail.md" "$LOOP_ENGINE/prompts/reviewer.md"; do
    for tok in $(grep -oE '(tools|guidelines|openspec|licenses|app)/[A-Za-z0-9_./-]+' "$f" | sed -e 's#[.,)]*$##' | sort -u); do
      case "$tok" in *'*'*) continue ;; esac
      [ -e "$LOOP_PROJECT_ROOT/$tok" ] ||
        fail "$(basename "$f") names $tok, which the project root does not hold"
    done
  done
  return 0
}
case_prompt_thePhasePromptNamesWhatItsShellRefuses() {
  # files: tools/loop/prompts/ tools/pi-shell-refusal.mjs tools/pi-trim-result.mjs guidelines/BuildGate.md tools/look.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text f rule probe verbs v notice_rule notice gate_rule
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'What your own shell and tools refuse' "the worker's prompt names what its own shell refuses"
  assert_contains "$text" 'stage nothing' "and that the commit is the run's and no step of the child's"
  assert_contains "$text" 'git stash' "and one git call the approval it can never be given refuses"
  assert_contains "$text" 'inline code' "and that the block names inline code as refused"
  assert_contains "$text" 'ctx_patch' "and the edit call whose hash refuses instead of a body read twenty turns ago"
  assert_contains "$text" 'tools/look.sh' "and the one call that answers a tree question"

  # A child can be handed one of three skeletons, and each has to state the block's heading: one without it leaves
  # that child with no block at all. The block's own text is asserted once, against the rendered `worker.md` prompt
  # (`$text`) above — not per skeleton, so a differing bullet in `worker-gate.md` is not held here.
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/worker-tail.md"; do
    [ -f "$f" ] || fail "no prompt skeleton at $f"
    assert_contains "$(cat "$f")" 'What your own shell and tools refuse' "$(basename "$f") states the block's heading"
  done

  # The case keeps no second copy of the policy's verb list: it is read out of the module, and every verb that module
  # carries has to be named in the block. A policy that gains a verb, or a prompt that drops one, fails here instead
  # of in a run.
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] || fail "nothing refuses a shell tree search: tools/pi-shell-refusal.mjs is not in the tree (issue #687)"
  probe="$d/policy.mjs"
  printf '%s\n' 'import { pathToFileURL } from "node:url";' \
    'const mod = await import(pathToFileURL(process.env.RULE).href);' \
    'console.log((mod.REFUSED_VERBS || []).join(" "));' > "$probe"
  verbs=$(RULE="$rule" node "$probe" 2>&1) || fail "the policy's own verb list could not be read: $verbs"
  [ -n "$verbs" ] || fail "tools/pi-shell-refusal.mjs exports no REFUSED_VERBS to keep the prompt's list beside"
  for v in $verbs; do
    assert_contains "$text" "\`$v\`" "the block names the verb the policy refuses, in the policy's own spelling: $v"
  done

  # Four skeletons quote the notice a cut result carries, and the notice is `trimNotice`'s string — so each quote is
  # held against it here rather than against a copy: a skeleton that keeps the old arm fails, and the module's own
  # output is asserted below.
  for f in "$LOOP_ENGINE/prompts/worker.md" "$LOOP_ENGINE/prompts/worker-gate.md" \
    "$LOOP_ENGINE/prompts/worker-tail.md" "$LOOP_ENGINE/prompts/reviewer.md"; do
    assert_contains "$(cat "$f")" 'ranges (ctx_read mode="lines:N-M")]' \
      "$(basename "$f") quotes the notice the module emits"
    assert_not_contains "$(cat "$f")" 'sed -n' \
      "$(basename "$f") names no shell range read beside the notice (issue #1007)"
  done

  # The block refused the shell search and then named a shell range read beside the tools: `sed -n 'N,Mp'` at the
  # end of that bullet, and again in the notice a cut result carries. Over `.pi/issue-loop/items` the calls aimed at
  # the child's own prompt are 675 (6.9 % of 9 811 read-verb calls) for 2 332 026 characters at 3 447 per call — the
  # archive's most expensive class per call, against `ctx_read`'s 1.5 k — and the child went back to its own prompt
  # in chunks of 100-230 lines (issue #1007). So the range is named as `ctx_read`'s own call, and no shell range read
  # stands beside it: the case fails for a prompt that puts the alternative back, and for a notice that carries it.
  assert_not_contains "$text" 'sed -n' \
    "the block names no shell range read beside the tools it hands the child (issue #1007)"
  assert_contains "$text" 'offset' "it names the read that pages a range instead"

  # The block renders `guidelines/BuildGate.md` §2's rule, so the section that owns the rule says what the prompt
  # says: the range of a known file is the tool's own call, and the shell read the policy does not refuse is named as
  # permitted for a log rather than as how a tree question is answered (issue #1007).
  gate_rule="$LOOP_PROJECT_ROOT/guidelines/BuildGate.md"
  assert_contains "$(cat "$gate_rule")" "A range of a known file is that tool" \
    "the guideline section the block renders names the tool's own call for a range of a known file"

  # The notice is the module's own string, not a copy of it: a mutation that puts the alternative back into
  # `trimNotice` reddens this, so the prompt and the notice the child actually reads cannot disagree.
  notice_rule="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$notice_rule" ] || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  probe="$d/notice.mjs"
  printf '%s\n' 'import { pathToFileURL } from "node:url";' \
    'const mod = await import(pathToFileURL(process.env.RULE).href);' \
    'console.log(mod.trimNotice("ctx_read", 20000, 8000));' > "$probe"
  notice=$(RULE="$notice_rule" node "$probe" 2>&1) || fail "the trim notice could not be read: $notice"
  assert_contains "$notice" 'ctx_read mode="lines:N-M"' \
    "the notice a cut result carries names the call that pages the rest"
  assert_not_contains "$notice" 'sed' \
    "and no shell range read beside it, so the prompt and the notice the child reads agree (issue #1007)"
  return 0
}
case_prompt_theGatePromptNamesTheWallAndTheWayThrough() {
  # files: tools/loop/prompts/
  local f text
  for f in "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/gate-own.md"; do
    [ -f "$f" ] || fail "no prompt skeleton at $f"
    text=$(cat "$f")
    assert_contains "$text" 'tool call' "$(basename "$f") names the call a gate can outlast"
    assert_contains "$text" 'ceiling' "…and the ceiling that ends it"
    assert_contains "$text" 'nohup' "…and starts the gate detached"
    assert_contains "$text" '{{EVIDENCE_DIR}}/gate.log' "…with its output in the evidence directory"
    assert_contains "$text" 'sleep ' "…polls that log"
    assert_contains "$text" 'tail -n' "…through the range read its own shell allows"
    assert_contains "$text" 'LOOP-GATE-REFUSED' "…naming the refusal a second gate meets instead of a restart"
  done
  return 0
}
case_prompt_theGateChildClassifiesItsOwnDelta() {
  # files: tools/loop/prompts/ tools/feature-list/
  local text f
  # Both shapes hand the completion to the same child: `worker-gate.md` where a fresh child runs the gate and
  # `gate-own.md` where the change child does, so a line only one of them owes is a line one shape never writes.
  for f in "$LOOP_ENGINE/prompts/worker-gate.md" "$LOOP_ENGINE/prompts/gate-own.md"; do
    text=$(cat "$f")
    assert_contains "$text" 'tools/feature-list/specs.json' \
      "the gate child is told the classification line its change owes (issue #914, $f)"
    assert_contains "$text" 'tools/feature-list/areas.json' \
      "…and the area catalogue the row's area is chosen from ($f)"
    assert_contains "$text" 'openspec/changes/' \
      "…and the change root its ids are read under ($f)"
    assert_contains "$text" '/specs/' \
      "…and the delta directory inside it, read before the archive moves it ($f)"
    assert_contains "$text" 'userVisible' \
      "…and the field the row's catalogue tag is read from the requirement the delta writes ($f)"
  done
  return 0
}
case_prompt_theClassificationArmIsBoundedToTheDelta() {
  # files: tools/loop/prompts/ tools/feature-list/
  local gate tail
  gate=$(cat "$LOOP_ENGINE/prompts/worker-gate.md")
  tail=$(cat "$LOOP_ENGINE/prompts/worker-tail.md")
  assert_contains "$gate" 'not this step' \
    "the arm states that an id this change does not introduce is not its step (issue #914)"
  assert_contains "$gate" 'blocked' "…and that such a red stays the item's blocked verdict"
  assert_not_contains "$tail" 'tools/feature-list/specs.json' \
    "the tail's skeleton names no write of the classification file"
  assert_contains "$tail" "no path outside the change" \
    "…and keeps its rule that the tail writes no path outside the change's evidence directory"
  return 0
}
case_prompt_aValueArrivesAsTheTextItWasHanded() {
  # files: tools/loop/lib.sh
  local d tpl out
  d=$(scratch)
  tpl="$d/template.md"
  printf 'start {{CMD}} end {{EVD}}\n' > "$tpl"
  out=$(bash -c '. "$1/lib.sh"; loop_render "$2" "CMD=cd x && nohup ./gate.sh > gate.log 2>&1 &" "EVD=/e/d"' \
    _ "$LOOP_ENGINE" "$tpl" 2>&1) || fail "the renderer refused: $out"
  assert_eq 'start cd x && nohup ./gate.sh > gate.log 2>&1 & end /e/d' "$out" \
    "a value arrives as the text it was handed, its ampersands included"
  return 0
}
case_prompt_workerIsHandedTheMeasureBlock() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt reference text measure conf
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  # The measuring block's long form is the file the prompt names since issue #1082: a turn re-reads the prompt, and the
  # block is consulted once when the question arises — so what the child is told is the two files read together, and
  # that is what is asserted here.
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "the reference file the prompt names was not rendered"
  text=$(cat "$prompt" "$reference")
  measure=$(sed -n 's/^LOOP_MEASURE_CMD="\(.*\)"/\1/p' "$LOOP_ENGINE/loop.conf")
  [ -n "$measure" ] || fail "the configuration names no measuring command"
  assert_contains "$text" "$measure" "the worker is handed the measuring command from loop.conf"
  assert_contains "$text" 'LOOP-MEASURE' "and the prefix the block's lines carry"
  assert_contains "$text" 'It runs none' "and that the block runs no check — the gate runs once"
  assert_contains "$text" 'cited, not read again' "a file read once is cited, never read a second time"
  # The number rule (issue #244): the worker is told that a quoted number is a command's output, and that a
  # number with neither the block nor a command behind it is not a claim — so it is the worker's job to leave it
  # out, not the reviewer's to catch a guess and buy a second round.
  assert_contains "$text" 'A number the change quotes is the output of a command in its record' \
    "the worker is told what makes a number a claim"
  assert_contains "$text" 'is not a claim' "and that a number with no command behind it is not one"
  assert_contains "$text" 'command in its record' "the rule names where a number's proof lives"
  assert_contains "$text" 'LOOP-MEASURE-SUITE cases=' "the declared case count is named as a block line"
  assert_contains "$text" 'LOOP-MEASURE-GATE seconds=' "and so is the gate's own measured timing"
  return 0
}
case_prompt_theChangeChildCitesTheMeasureBlockAndRunsNoSuite() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt reference text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  # The split of the block between the two children is one of the blocks the prompt consults since issue #1082, so the
  # child is told it by the prompt and by the reference file the prompt names — the two files are read together here.
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "the reference file the prompt names was not rendered"
  # The section is wrapped prose, so the text is flattened before it is asserted: the sentence that carries the rule
  # straddles a line break (`… the cases your` / `delta reaches: …`), and a literal substring over the wrapped text
  # fails on the paragraph's line breaks rather than on the rule. Item #816's own gate was red on exactly that: its
  # case was written while `worker.md` held the sentence on one line, a later commit rewrapped the paragraph, and the
  # red case was landed unread (`items/816/gate.log:1201` — `loop-selftest: 1 of 357 cases failed`).
  text=$(cat "$prompt" "$reference" | tr '\n' ' ')
  assert_contains "$text" 'gate owns the full selection' \
    "the change child is told the block's check lines belong to the gate (issue #816)"
  assert_contains "$text" 'the named red case and the cases your delta reaches' \
    "and which selection is its own"
  assert_contains "$text" 'cite the block' \
    "so every other check is cited from the block rather than run"
  # The absence half: the template is an engine file, so it names no project command — and the gate's own narrowed
  # selection is the one command a child that ran it would be handed.
  assert_not_contains "$text" '--from-git' \
    "no gate selection stands in the change child's prompt as a command to run"
  assert_not_contains "$text" 'run the whole suite' \
    "and no instruction to run the suite stands beside the split"
  return 0
}
case_prompt_thePreGateRoundRefusesOnlyWhatTheGateCannotSettle() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/prompts/pre-gate-review.md tools/loop/prompts/reviewer.md tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt.md"
  [ -f "$prompt" ] || fail "the round before the gate was not rendered: no prompt at $prompt"
  # Flattened for the same reason as its sibling: the asserted sentences are wrapped prose.
  text=$(tr '\n' ' ' < "$prompt")
  assert_contains "$text" 'check the gate will run' \
    "the round is told a check the gate owns is not its to refuse (issue #816)"
  assert_contains "$text" 'for want of a log' \
    "and that no log the change child did not produce makes such a check unproven"
  assert_contains "$text" 'the gate cannot settle' \
    "and what it may refuse instead"
  assert_contains "$text" "the measuring command's block" \
    "citing the measuring command's block as the line such a verdict stands on"
  # The round before the gate is the same reviewer handed one more section, so the clause issue #954 added beside the
  # output contract reaches it too: it is the round of the two that ran twice per item asking whether to start.
  assert_contains "$text" 'non-interactive' \
    "and that this round is non-interactive like the round that follows the gate (issue #954)"
  assert_contains "$text" 'never ask a question' \
    "because neither round has a person to answer one"
  return 0
}
case_prompt_thePackageCarriesTheChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  package="$p/.pi/issue-loop/items/31/work-package.md"
  [ -f "$package" ] || fail "no work package was written for the tier-B item"
  assert_eq "1" "$(grep -c '^<<<ITEM_CHANGE$' "$package" || true)" "exactly one opening delimiter"
  assert_eq "1" "$(grep -c '^ITEM_CHANGE$' "$package" || true)" "exactly one closing delimiter"
  assert_contains "$(cat "$package")" "change: add-prepared-change" "the block names the change"
  assert_contains "$(cat "$package")" \
    "path: $p/.pi/worktrees/loop/openspec/changes/add-prepared-change" "the block names its path in the worktree"
  assert_contains "$(cat "$package")" "readiness: LOOP-CHANGE-READY: ok" "the block quotes the readiness verdict"
  assert_contains "$(cat "$package")" "decisions: 1" "and the decision a person recorded"
  [ -f "$p/.pi/worktrees/loop/openspec/changes/add-prepared-change/design.md" ] ||
    fail "the change was not in the worktree the worker was handed"
}
case_prompt_aTierAItemSaysSo() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  package="$p/.pi/issue-loop/items/21/work-package.md"
  [ -f "$package" ] || fail "the work package was not written"
  assert_eq "1" "$(grep -c '^<<<ITEM_CHANGE$' "$package" || true)" "exactly one opening delimiter"
  assert_eq "1" "$(grep -c '^ITEM_CHANGE$' "$package" || true)" "exactly one closing delimiter"
  assert_contains "$(cat "$package")" "change: none" "the block states that the item names no change"
  assert_eq "1" "$(grep -c '^change: ' "$package" || true)" "and states nothing else in its place"
}

# Issue #959: row 5 asked whether an item "fits one capability delta and one change (bounded files)" and named no
# measure, so `too-wide` was a judgement each child took from scratch — cheap when taken, expensive when not. The run of
# 2026-11-17T10:58Z paid 8.29 Mtok for six refusals and 78.7 Mtok (65.4 %) for the four items the same gate admitted onto
# one 4 379-line engine file, all four of which ended `blocked` on the change not fitting one child. The census row 5
# names is the one Phase A already takes, so the row costs no second reading; the record is what the next run reads.
case_prompt_theTooWideRowCountsTheSurfaceBeforeTheVerdict() {
  # files: tools/loop/prompts/ tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p text prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'counted, not judged' \
    "row 5 decides the too-wide verdict by a count and not by a fresh judgement (issue #959)"
  assert_contains "$text" 'LOOK: <n> matches in <m> files' \
    "and names the census Phase A already took as that count, so the row costs no second reading"
  assert_contains "$text" 'a tenth of the turns' \
    "and the bound the count is read against"
  assert_contains "$text" 'LOOP_CHILD_TURNS_MAX_WORKER' \
    "which is the turns the worker role is given, named as the key the child reads it from"
  assert_contains "$text" 'surface: <n> sites over <m> files' \
    "and the record the skip carries, so a later reader reads a number rather than an estimate"
  assert_contains "$text" 'the epic the children are filed under' \
    "and the split the refusal proposes, which is what refiles the item as children (issue #959)"
}
case_prompt_theBookkeepingRulesAreInThePrompt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prompts/worker.md tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt text
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  text=$(cat "$prompt")
  assert_contains "$text" 'layout.tsv' "the prompt names the layout bound a grown engine file raises"
  assert_contains "$text" 'raised in the same commit' "and that the row is raised in the same commit"
  assert_contains "$text" 'a row raised without its reason is refused' \
    "and that a raised row without its reason is refused (issue #1534)"
  assert_contains "$text" 'tests/loop-case-index.sh' "the prompt names the arm a case owes in the case index"
  assert_contains "$text" 'row in the cases file' "and the row a case owes in its cases file"
  assert_contains "$text" 'shared.tsv' "the prompt names the shared-name declaration a moved name regenerates"
  assert_contains "$text" 'layout_shared_awk' "and the command that regenerates it"
  assert_contains "$text" 'rows' "with the rows mode that emits the declaration"
}
