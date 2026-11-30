# run-1 — the `run#` group's bodies 1.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# The reader is the project's and the engine knows only its **exit status**, so a case needs no provider and no
# network: a stub written into the throwaway project answers with the status and the lines a real reader would. It
# is written under the project's `.pi/` because that directory is gitignored — a plain file beside the tree would
# make the project dirty, which the run refuses before its pre-screen (issue #284).
# The switch has to be **explicit**, because the reader belongs to one provider: a run whose children are configured
# for another provider spends that provider's quota and nothing of the reader's, so a reader left armed would hold the
# run for a window it is not spending (measured on this reader: six hours of "the weekly quota has 0 % left"). Which
# provider a run spends is a project value the engine may not name (D1), so the operator says it — and the header is
# where the run records which of the three ways it took: the configuration, `--no-quota`, or the environment.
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
# The pause and the resume, end to end: the reader holds once, naming an instant one second away, and goes the
# second time. The run prints the pause, records it, and works the item — and the state it leaves says the end was
# the item cap, never a quota.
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
case_run_skipEscalationCarriesTheDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: needs-decision\nLOOP-ROOT-CAUSE: the two rows disagree about the same number\nLOOP-RED-TEST: none — nothing compiled was touched\nLOOP-DECISION: merge the two rows, or keep both and mark the newer authoritative?\nMerging loses the older wording; keeping both costs one row. Recommend merging.')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  # The item must be answerable from itself: the escalation carries the question, not only the news that one
  # is needed.
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "one escalation comment"
  assert_contains "$(grep 'issue comment' "$GH_STUB_RECORD")" 'merge' \
    "the escalation comment carries the worker's question"
  assert_contains "$(cat "$GH_STUB_RECORD")" '--add-label agent/needs-decision' "and marks the item as awaiting one"
}
# The answer a person recorded has to reach the worker's package (issue #196). Without it a fresh child
# re-derives the question the answer settled: `Decision: 2` was recorded at 04:52, the same fork was asked again
# at 08:48 with its options renumbered, and the recorded `2` came to mean a different option than the one it
# answered. The item's body still says "bounds to settle", because nothing amends it — the package is where a
# settled question has to be readable.
case_run_workPackageCarriesTheRecordedDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p package
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decided)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || fail "the run failed"
  package="$p/.pi/issue-loop/items/22/work-package.md"
  [ -f "$package" ] || fail "no work package was written for the decided item"
  assert_contains "$(cat "$package")" '<<<ITEM_DECISION' "the package carries a decision block"
  assert_contains "$(cat "$package")" 'recorded: 2026-10-21T04:52:39Z' "with the answer's own timestamp"
  assert_contains "$(cat "$package")" 'question: **The decision:** which bound' "and the question it answered"
  assert_contains "$(cat "$package")" 'decision: 2' "and the answer itself"
  assert_eq "1" "$(grep -c '^ITEM_DECISION$' "$package" || true)" "exactly one closing marker"
}
# A shaping verdict (capability `shaping-inbox`) writes the shaping label in the *same* call as the hold and its
# one-line accounting: one `update.sh` write, so there is no window in which the item is held and nameless to the
# queue that exists for it. The comment the same call posts opens with the verdict word, because the queue prints
# the item's own record rather than a summary of it.
case_run_aShapingVerdictWritesTheLabel() {
  # files: tools/loop/labels.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p log out status edit
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  log="$d/gh-shaping.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_labels "$p" too-wide 21 --reason "six capability deltas would have to land together" \
    --evidence "the item dir, the branch, the red test" 2>&1); status=$?
  assert_eq "0" "$status" "a shaping verdict writes its hold: $out"
  assert_eq "1" "$(grep -c 'issue edit' "$log" || true)" "the hold and the label are one write"
  edit=$(grep 'issue edit' "$log")
  assert_contains "$edit" "--add-label agent/needs-shaping" "the shaping label rides that write"
  assert_contains "$edit" "--add-label status/on-hold" "beside the hold it explains"
  assert_contains "$edit" "--remove-label status/open" "and replaces the state the item carried"
  assert_contains "$out" "agent/needs-shaping" "the call reports the label it wrote"
  # The first line names the verdict and states what it means for the reader: the item wants splitting, and no
  # verb in this tooling can split it.
  assert_contains "$(cat "$log")" "too-wide: the item wants splitting" "the comment's first line names the verdict"
  assert_contains "$(cat "$log")" '**The shaping:** six capability deltas' "and carries the clause that produced it"

  # The other two verdicts the profile names behave the same way, and `needs-diagnosis` keeps the decision label
  # it already wrote and takes no shaping label (#738).
  for verdict in unspecifiable not-spec-shaped; do
    : > "$log"
    run_labels "$p" "$verdict" 21 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
      fail "$verdict was refused"
    assert_contains "$(cat "$log")" "--add-label agent/needs-shaping" "$verdict writes the shaping label"
  done
  : > "$log"
  run_labels "$p" needs-diagnosis 21 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
    fail "needs-diagnosis was refused"
  assert_contains "$(cat "$log")" "--add-label agent/needs-decision" "needs-diagnosis keeps the decision label"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "and writes no shaping label, which the profile does not name"
}
# A verdict the profile does not name as a shaping verdict keeps the bare hold it wrote before this capability:
# the list is the project's judgement, and `needs-target` is a hold without a reshaping in it.
case_run_aVerdictOutsideTheListWritesNoLabel() {
  # files: tools/loop/labels.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  log="$d/gh-hold.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_labels "$p" needs-target 21 --reason "the claim names no target" --evidence "the item dir" 2>&1); status=$?
  assert_eq "0" "$status" "a hold outside the list is still written: $out"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "the hold is the state it wrote before"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "and no shaping label is written"
  assert_not_contains "$(cat "$log")" "**The shaping:**" "nor does its comment claim a shaping statement"

  # A project that names no shaping verdict declares the list empty, and then no verdict at all writes the label
  # (capability `shaping-inbox`, D2): the list is a declaration, and the hold is still written and accounted for.
  jq '.roles.shapingVerdicts = []' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not empty the shaping list"
  : > "$log"
  out=$(run_labels "$p" too-wide 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  assert_eq "0" "$status" "a skip in a project with no shaping verdicts is still written: $out"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "with its hold"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "and no shaping label, because no verdict is named"

  # A profile written before this capability omits both shaping keys altogether. That is the empty declaration,
  # not a half-adapted profile: the run starts, writes its hold, and names no shaping label (task 1.3).
  jq 'del(.roles.shapingAgent, .roles.shapingVerdicts)' "$p/tools/tooling.json" > "$p/tools/tooling.json.new" &&
    mv "$p/tools/tooling.json.new" "$p/tools/tooling.json" || fail "could not drop the shaping keys"
  : > "$log"
  out=$(run_labels "$p" too-wide 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  assert_eq "0" "$status" "a profile that omits the keys still runs: $out"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "and writes the hold it always wrote"
  assert_eq "0" "$(grep -c 'needs-shaping' "$log" || true)" "with no shaping label"
}
# Shaping work is unbounded by nature, and the ceiling exists because unanswered *decisions* stop new work: an
# item carrying the shaping label must therefore not count against it, or a run refuses for a queue it cannot
# fill (capability `shaping-inbox`, Non-Goals).
case_run_theShapingInboxDoesNotCountAgainstTheCeiling() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prescreen.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario shaping)
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 2 2>&1); status=$?
  assert_eq "0" "$status" "five shaping items do not stop a run under a ceiling of two: $out"
  assert_not_contains "$out" "await a decision" "the ceiling counts the decision label only"
  assert_contains "$out" "nothing eligible" "the shaping items are holds, so no work is queued"
  assert_eq "0" "$(grep -c 'needs-decision' "$GH_STUB_RECORD" || true)" "and nothing is escalated for them"
}
# The profile's declaration and the run's write agree (issue #738): `roles.shapingVerdicts` is the one place that
# says which skip verdicts carry the shaping label, so the labels a `needs-diagnosis` skip leaves on the item are
# exactly the set that list implies — no more. On the base the two disagreed: the list named the verdict while the
# run's skipped arm escalates it, so the item landed in the decision queue carrying no shaping label at all, and
# nothing said the two artifacts were meant to be one answer.
case_run_aNeedsDiagnosisSkipCarriesTheLabelsTheProfileNames() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log expected adds
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: two mechanisms explain the symptom
LOOP-RED-TEST: Demo#case was never reached
LOOP-DECISION: split the item into the two mechanisms, or retire it?' 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  log=$(cat "$GH_STUB_RECORD")
  # The set is read from the profile itself, so the case asserts the two artifacts agree rather than repeating one
  # of them: the decision label the escalation always writes, the hold it records, and the shaping label only when
  # `roles.shapingVerdicts` names the verdict. The write read is the skip's own — the one that adds the hold — so
  # the `agent/in-progress` the run's pick added earlier is not counted as part of the skip.
  expected=$(jq -r --arg v needs-diagnosis '.roles
    | ([("agent/" + .decisionAgent), "status/on-hold"]
       + (if ((.shapingVerdicts // []) | index($v)) then ["agent/" + .shapingAgent] else [] end))
    | sort | join(" ")' "$p/tools/tooling.json") || fail "could not read the label set the profile names"
  adds=$(printf '%s\n' "$log" | grep 'issue edit' | grep -- '--add-label status/on-hold' \
    | grep -o -- '--add-label [a-z/-]*' | sed 's/--add-label //' | sort | paste -sd' ' -)
  assert_eq "$expected" "$adds" \
    "the item carries exactly the labels roles.shapingVerdicts names for a needs-diagnosis skip (issue #738)"
}
# A blocked verdict that carries no question of its own leaves the run one two-way choice to state — retry the item,
# or abandon it — so the queue holds something a person can answer rather than a reason nobody can act on (issues
# #225, #194). The run's own sentence is the last resort: a worker that wrote `LOOP-DECISION` is quoted instead
# (`run#aBlockedItemCarriesTheWorkersDecision`, #960).
case_run_blockedItemAsksItsOwnQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1)
  body=$(grep 'issue comment' "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_contains "$body" 'The decision:' "the escalation carries a decision field, not only a reason"
  assert_contains "$body" 'retry' "the question names the first option"
  assert_contains "$body" 'abandon' "and the second"
}
# The run's own sentence is the fallback, not the rule: a worker that reached a fork writes it in `LOOP-DECISION`,
# and a block that ends before any review round has no reviewer to quote — so the escalation carries the worker's
# question. Measured on #894 (2026-11-17): the child's report held three options and a recommendation, the item was
# escalated with "retry the item, or abandon it", and the fork was only findable by reading the child's evidence
# directory — the state a person cannot answer, which is the defect #194/#225 closed from the other side (filed as
# #960).
case_run_aBlockedItemCarriesTheWorkersDecision() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out body
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" 'LOOP-VERDICT: blocked
LOOP-ROOT-CAUSE: the conversion is 170 sites and one child cannot finish them
LOOP-DECISION: land the writer alone and file the conversion, or chain a child per phase | recommended: land the writer' \
    'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run failed: $out"
  body=$(grep 'issue comment' "$GH_STUB_RECORD" 2>/dev/null || true)
  assert_contains "$body" 'land the writer alone and file the conversion' \
    "the escalation carries the question the worker wrote"
  assert_not_contains "$body" 'retry the item, or abandon it' \
    "and not the run's own sentence, which is the fallback for a block that holds no question"
}
# One item the tracker will not answer for is *unknown*: not a verdict about that item, and not the end of the run.
# The pre-screen has read that rule since #231 — a candidate it cannot read is recorded as unreadable and the screen
# continues — and the run's own per-item read was the last place that turned the same unknown into a `stop_run`, so
# one unanswered read cost a run the budget it had left (measured 2026-11-06: the 480-minute run ended at 03:31Z
# with 108 minutes and 69 item slots unspent — `.pi/issue-loop/runs/2026-11-06T21:19:06Z.json`: 480 min − 372 min
# elapsed = 108 min, 80 item slots − 11 recorded = 69). The read is the seam's own (`tools/issues/lib.sh`), so what
# reaches the run is the failure the seam handed back: a refusal it passes through without retrying, or a transport
# failure it retried and reported as `tracker-unreachable`.
case_run_anUnreadableItemIsNotTheEndOfTheRun() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local p out reason note
  p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The run's read is the one that asks for the comments (`run.sh`, the per-item read); the pre-screen's asks for the
  # six fields alone, so this refusal reaches the read that happens once per item and leaves the screen that built
  # the queue answered.
  export GH_STUB_READ_FAIL="author,state,comments"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1)
  unset GH_STUB_READ_FAIL
  assert_eq "21" "$(jq -r '.items[0].issue // "none"' "$(state_file "$p")")" \
    "the item the tracker did not answer for is recorded rather than left unrecorded: $out"
  assert_eq "blocked" "$(jq -r '.items[0].result // "none"' "$(state_file "$p")")" \
    "recorded as a block, the result the refusal streak and the report's tallies read"
  assert_eq "unreadable" "$(jq -r '.items[0].verdict // "none"' "$(state_file "$p")")" \
    "recorded as unreadable, the word the pre-screen already writes for the same unknown"
  assert_contains "$out" "could not be read" "the console says the item was not answered for"
  assert_contains "$out" "Could not resolve" "and carries the CLI's own words, as the pre-screen's line does"
  note=$(jq -r '.items[0].note // ""' "$(state_file "$p")")
  assert_contains "$note" "Could not resolve" "and the record carries the CLI's own words"
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  assert_not_contains "$reason" "could not read" "the run does not end on that one item"
  assert_eq "item cap reached (1/1)" "$reason" \
    "it ends on its own bound instead, having spent the slot on the item it could not read"
}
# A falsification is the one skip whose finding is not a question: the run holds the number that settles the
# item, so closing it as mis-diagnosed is the same two artifacts a fix closure posts (openspec change
# `falsified-items-close-in-the-loop`).
case_run_falsifiedSkipClosesWithItsMeasurement() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_FALSIFIED_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # a falsification leaves the tree at the base\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "item cap reached (1/1)" "$(jq -r '.run.stop.reason // "-"' "$(state_file "$p")")" \
    "the run worked its one item and stopped on the cap"
  assert_eq "falsified" "$(jq -r '.items[0].result // "none"' "$(state_file "$p")")" \
    "the item is recorded apart from a fix and from a skip: $(jq -c '.items' "$(state_file "$p")")"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure happened"
  assert_contains "$log" "issue close" "the item is closed"
  assert_contains "$log" "12-17 ms" "the closure carries the measurement"
  assert_contains "$log" "mis-diagnosed" "and names the reason: the named cause does not hold"
  assert_not_contains "$log" "--add-label agent/needs-decision" "no decision label is written"
  # A falsification reports no gate line, so the run starts no tail child (issue #744): the item's one measurement is
  # the whole of its work, and a second child would have an archive to write that this item never made.
  assert_eq "0" "$(grep -c '^prompt: worker-tail-prompt.md' "$PI_STUB_LOG" || true)" \
    "a report with no gate line starts no tail child"
}
# Without the number the claim is a question again: two of the three halves is an escalation, not a finding.
case_run_falsificationWithoutAMeasurementIsEscalated() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf '%s\n' "$STUB_FALSIFIED_REPORT" | grep -v '^LOOP-MEASURED:')" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # nothing was changed\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "without a measurement it is a skip"
  assert_contains "$log" "--add-label agent/needs-decision" "and it is escalated"
  assert_contains "$log" "--add-label status/on-hold" "with the state that holds it"
  assert_not_contains "$log" "issue close" "nothing is closed"
}
# Closure disabled: the evidence is posted and the item stays open — the run does not reopen the question it
# already answered.
case_run_mayCloseNoKeepsAFalsificationOpen() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_FALSIFIED_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # a falsification leaves the tree at the base\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --may-close no 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "falsified" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the finding is recorded"
  assert_eq "skipped" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "the closure is left to a person"
  assert_contains "$log" "issue comment" "the evidence is still posted"
  assert_not_contains "$log" "issue close" "the item stays open"
  assert_not_contains "$log" "status/retired" "no settled state is written"
  assert_not_contains "$log" "--add-label agent/needs-decision" "no decision label is written"
}
# A falsification is a claim about an unchanged tree. The review round may run a corrective worker that commits,
# so the claim is read again after the review: a falsified item whose tree moved is a change, and closing it as
# mis-diagnosed would close on evidence nobody reviewed.
case_run_falsificationWithAChangedTreeIsBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_FALSIFIED_REPORT" 'BLOCKING: the measurement does not cover the blamed mechanism
LOOP-BLOCKING: 1
VERDICT: FAIL'
  # the round-2 worker commits; the round-2 reviewer then accepts, so the only thing that changed between the
  # claim and the closure is the tree
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker-prompt-round2.md)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the fix\n' > demo-fix.txt
    ;;
  reviewer-prompt-2.md)
    printf 'VERDICT: PASS\n' > "$PI_STUB_REPORT_REVIEWER"
    ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a falsification whose tree moved is blocked, not closed"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "the tree moved during its review" \
    "and the note names what contradicted the claim"
  assert_not_contains "$log" "issue close" "nothing is closed"
  assert_contains "$log" "--add-label agent/needs-decision" "the item is escalated instead"
}
case_run_preflightRefusalStopsBeforeAnyWork() {
  # files: tools/issues/tests/fixtures/scenarios/outsider/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR="$LOOP_ISSUE_FIXTURES/scenarios/outsider"
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "3" "$status" "an unauthorised identity stops the run"
  assert_contains "$out" "not authorised" "the stop names the reason"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created before the identity was checked"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "no label was written"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
# A run whose project tree is not checked out on the base branch cannot land anything: the landing step merges
# into that tree (`worktree.sh` merge-item, and adopt-item from the pre-screen), and nothing there verifies it. The
# run is refused before the pre-screen is paid for, and the reason and the remedy are on the record — the two
# alternatives were measured: refusing at the merge spends an item's whole budget, and a checkout that merely
# fast-forwards to the item's branch closes the item with its fix never on the base (issue #301's review,
# 2026-10-24).
case_run_aCheckoutOffTheBaseBranchIsRefusedBeforeThePreScreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  git -C "$p" switch -c fix/issue-44-a-feature-branch >/dev/null 2>&1 ||
    fail "could not create the feature branch"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "5" "$status" "a run whose checkout is not the base branch is refused"
  assert_contains "$out" "fix/issue-44-a-feature-branch" "the refusal names the branch the tree is on"
  assert_contains "$out" "git -C $p switch main" "and the remedy, as a command"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "not the base branch main" "the reason is recorded, so the report can say why"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "the pre-screen was not paid for"
  assert_eq "0" "$(jq -r '.items | length' "$f")" "and no item was started"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  return 0
}
# The start-time pre-flight reads the checkout this tree holds (issue #301) and the dirt in the kept worktree, and not
# the uncommitted work in the tree the landing step merges into — which only `worktree.sh`'s `merge-item` and
# `adopt-item` read, at the end of an item's life. Measured over this loop's archive (#798): four items were recorded
# `unmergeable` for exactly that reason (#668, #675, #769, #782), the last of them for the two files a person had left
# in the tree, so one dirty pair cost a run and two items before any refusal was read. The refusal is the pre-flight's
# and not a cleanup: the run's own leftovers are already kept as the item's own patch, and what is left in this tree
# may be an edit its owner made while no run was live — which is why `--reset-worktree` is not offered here.
case_run_aDirtyProjectTreeIsRefusedBeforeThePreScreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  printf 'wip\n' > "$p/tools/wip-notes.txt"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "5" "$status" "a run whose project tree carries uncommitted work is refused"
  assert_contains "$out" "tools/wip-notes.txt" "the refusal names the path its tree carries"
  assert_contains "$out" "the run cannot tell its own leftover" "and says what it may not decide, so nothing is discarded"
  assert_not_contains "$out" "loop: pre-screen ·" "the pre-screen was not paid for"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "tools/wip-notes.txt" "the reason records the path, so a later reader has it"
  assert_contains "$out" "$reason" "and the printed report names it too"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "no queue was built"
  assert_eq "0" "$(jq -r '.items | length' "$f")" "and no item was started"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "no label was written — no adoption was attempted and nothing was escalated"
  [ -f "$p/tools/wip-notes.txt" ] || fail "the refusal discarded the file it found"
  return 0
}
case_run_decisionCapRefusesToStart() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  stub_success "$d"
  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 3 2>&1); status=$?
  assert_eq "5" "$status" "the decision cap refuses to start"
  assert_contains "$out" "await a decision" "the refusal names the condition"
  assert_contains "$out" "#41" "the open decisions are printed"
  assert_contains "$out" "#43" "all of them are printed"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although the run refused"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
# The cap counts the questions a person can answer, and only those (#745). An item whose owner removed
# `agent/eligible` is parked: the pre-screen never offers it, so no run may answer it, and it must not spend a
# slot of the cap that stops work on the items a person can answer. Measured 2026-11-02 on the live tracker —
# 13 items carried the decision label, 9 of them were candidates, and the recorded cap of 10 refused every run.
case_run_decisionCapCountsOnlyCandidates() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario parked-decisions)
  stub_success "$d"

  # The candidates alone reach a cap of two: the run refuses, names the count it compared, and prints the
  # candidates — never the parked decision, which nobody can answer.
  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 2 2>&1); status=$?
  assert_eq "5" "$status" "two candidate decisions reach a cap of two"
  assert_contains "$out" "2 of the 3 item(s) that await a decision are candidates" \
    "the refusal names both counts, so the count it compared is visible"
  assert_contains "$out" "#41" "the candidate decisions are printed"
  assert_contains "$out" "#42" "both of them"
  assert_not_contains "$out" "#45" "the parked decision is not printed"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although the run refused"

  # The parked decision carries the label but is no candidate: three items are labelled, two are questions. A cap
  # of three is therefore free, and the run works the one item that asks nothing instead of refusing (#745).
  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 3 2>&1); status=$?
  assert_eq "0" "$status" "a parked decision does not stop a run whose candidates are below the cap: $out"
  assert_not_contains "$out" "refusing to start" "and nothing is refused"
  assert_eq "46" "$(jq -r '.items[0].issue' "$(state_file "$p")")" "the eligible item is the one worked"
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "and it is the only item the run spent"
}
# The cap that refuses a run is a refusal, and a refusal records why the run ended: this arm printed its two
# counts and the candidates and then left through a bare `exit`, so `run.stop` stayed empty and `report.sh` read
# the state as a process that was killed — "budget left unknown: … it was killed and recorded no stop" — once
# the pid was gone. The pre-screen arm was repaired the same way (#227); this is the arm that was left behind
# (#787). The reason carries the two counts the refusal compared and the decisions it printed, because the
# record is the only thing a later reader of a refusal has.
case_run_theDecisionCapRecordsItsStopReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 --max-decisions 3 2>&1); status=$?
  assert_eq "5" "$status" "three candidate decisions reach a cap of three"
  f=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "3 of the 3 item(s) that await a decision are candidates, and the cap is 3" \
    "the refusal is the run's stop reason, naming both counts it compared: $out"
  assert_contains "$reason" "#41" "and one of the decisions it printed"
  assert_contains "$reason" "#43" "all of them"
  assert_contains "$out" "stop: the decision cap refuses the start" "the end is announced as the run's own stop"

  # What a later reader has is the record, read after this run's process is gone: a state whose `run.stop` is
  # empty is the shape of a crash, so the report prints the refusal it now holds and neither of those sentences.
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "stop: the decision cap refuses the start" "the report prints the recorded refusal"
  assert_not_contains "$out" "recorded no stop" "not the shape of a run that recorded nothing"
  assert_not_contains "$out" "it was killed" "and not the sentence a killed process leaves"
}
# A run that ends because the pre-screen could not reach a verdict records that reason. Before 2026-10-27 the `*)`
# arm of the pre-screen verdict was a bare `exit "$prescreen_status"`: the lock came off through the EXIT trap while
# `run.stop` stayed empty, so the state file then read "the run that wrote this state is gone — its process is not
# running and it recorded no reason", which is the shape of a crash rather than of a refusal.
case_run_aFailedPreScreenRecordsItsStopReason() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prescreen.sh tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  local d p out status reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_success "$d"
  export GH_STUB_READ_FAIL="gh issue view"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  unset GH_STUB_READ_FAIL
  assert_eq "2" "$status" "an unanswered tracker ends the run"
  assert_contains "$out" "stop: the pre-screen ended with exit 2" "the end is announced as itself"
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  assert_contains "$reason" "pre-screen" "and the state keeps the reason: $reason"
  assert_contains "$reason" "no work was started" "naming what the exit did not do"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although no item was picked"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
# A repository whose `core.bare` is true is not a work tree. `git status` still answers, so the run looks healthy
# and lands nothing: every merge, fast-forward and commit in it is refused, and the run reports a merge it could
# not take (issue #241, measured 2026-10-21: five refused fast-forwards in the project tree, `core.bare` → `true`,
# `rev-parse --is-inside-work-tree` → `false`). The run refuses before it writes, and says what repairs it.
case_run_refusesARepositoryThatIsNotAWorkTree() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  git -C "$p" config core.bare true || fail "this case could not put the fixture's repository into the state it tests"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  git -C "$p" config core.bare false
  assert_eq "5" "$status" "a repository that is not a work tree refuses the run: $out"
  assert_contains "$out" "core.bare=true" "the refusal names the setting behind it"
  assert_contains "$out" "git config core.bare false" "and the one command that repairs it"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was created although the run refused"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
case_run_oneItemOrderIsFixed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompts
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  prompts=$(grep '^prompt:' "$PI_STUB_LOG" | awk '{print $2}')
  # One item is three processes since issue #744: the gate child, the tail child the run starts from its gate line,
  # and the reviewer of the change they produced — in that order.
  assert_eq "3" "$(printf '%s\n' "$prompts" | grep -c .)" "one item starts exactly three processes"
  assert_eq "worker-prompt.md worker-tail-prompt.md reviewer-prompt-1.md" "$(printf '%s' "$prompts" | paste -sd' ' -)" \
    "the gate child runs first, the tail second and the reviewer third"
  # the child is given a prompt file and nothing else: no tracker credential, no token, no label. The adapter
  # a project names in `LOOP_AGENT_CMD` legitimately adds its own flags (the output mode it selects), so the
  # assertion is on where the prompt sits and on what must be absent — not on a word count a wrapper changes.
  first_argv=$(sed -n 's/^argv://p' "$PI_STUB_LOG" | head -1)
  assert_eq "$p/.pi/issue-loop/items/21/worker-prompt.md" "$(printf '%s' "$first_argv" | awk '{print $NF}')" \
    "the prompt file is the child's last argument, and nothing follows it"
  assert_not_contains "$first_argv" "GH_TOKEN" "no tracker credential reaches the child"
  assert_not_contains "$first_argv" "label" "no label-writing argument reaches the child"
}
case_run_childClaimWithoutCommitIsBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # a child that reports success and produces nothing: the wrapper must not close the item
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1)
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "the item was recorded"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a claim without a commit is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "base commit" "the reason names what was missing"
  # …and a record that carries no outside-write reading keeps the sentence as it is (issue #983): the clause the
  # sibling case `run#anEmptyTreeWithAnOutsideWriteNamesThePaths` reads is a qualification, not a replacement, and a
  # child that wrote nowhere else must not be told its work is in the caller's tree.
  assert_not_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "caller's tree" \
    "a child that wrote nothing outside its tree carries no claim about the caller's tree"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item was not closed"
}
# The same claim read where the run can still refuse what follows it (issue #797). The outcome block's arm names an empty
# tree and stays there as the invariant, but it is the *last* thing the run reads: eight records over the archive (seven
# issues, #91 twice) were recorded `blocked` on it, and every one of them learned it after the item's most expensive phase
# had been paid — a gate phase is 20–22 min of a 40–50 min item (measured 2026-11-06, `runs/2026-11-06T11:44:21Z.json`).
# With the gate deferred to a child of its own (issue #758) the run holds the child's answer and the tree *before* that
# child starts, so an answer that claims a change beside a tree still at the base is refused there: no reviewer, no gate
# child, no tail, and the item blocked on the reason that arm writes anyway.
case_run_anEmptyTreeIsRefusedBeforeTheGateChild() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out prompts item state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child answers the shape a deferred gate is read from — the diff marker and no verdict — and leaves the
  # tree exactly as it found it, which is the whole of what a child that committed nothing leaves behind.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child claims the change and leaves the tree exactly as it found it\n' \
    > "$d/worker-action.sh"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  state=$(state_file "$p")
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  # The item is recorded at all: a run that ends on its own stop writes none, and that is a different fault (the arm
  # `run#aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault` owns) — so it is named here with the run's own last words.
  assert_eq "1" "$(jq -r '.items | length' "$state")" \
    "the item is recorded — the run said: $(printf '%s' "$out" | grep '^stop:' | tail -1)"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$state")" "a claim with nothing committed is blocked"
  assert_contains "$(jq -r '.items[0].note' "$state")" \
    "reported success but the tree is still at the base commit — nothing was committed" \
    "and the reason is the one the outcome block's arm already writes"
  # …and the block names the class of the arm that stopped it (issue #865): `stopReason` was `null` on 108 of the
  # archive's 127 blocked items and the table's `stop` column printed `-` for each, so "items blocked at a bound"
  # counted 6 of 127 and a reader could not tell a tree that committed nothing from an escalation or a broken child.
  assert_eq "uncommitted" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "the block names the class of the arm that stopped it, not a null mechanism"
  # …and it is stated as the item's block, not as the run's own stop: a child that answered the diff marker read the
  # item, so nothing here is "no part of it was read".
  assert_not_contains "$out" "could not start" "the answer is not read as a child that never started"
  # One child and no more: the reviewer and the gate child the split would start, and the tail the gate's own line would
  # start, are exactly what the reading refuses.
  prompts=$(grep '^prompt:' "$PI_STUB_LOG" | awk '{print $2}')
  assert_eq "worker-prompt.md" "$(printf '%s' "$prompts")" "the change child is the only child the run starts"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "empty-tree")] | length' "$state")" \
    "the reading that ended the item is recorded as a step of its own"
  assert_contains "$(jq -r '[.steps[] | select(.name == "empty-tree") | .note] | join(" | ")' "$state")" \
    "before any gate child" "and the step says the item ended at that reading"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "pre-gate-review" or .name == "worker-gate" or .name == "worker-tail")] | length' "$state")" \
    "no round, no gate child and no tail is started for a tree there is nothing to read, run a gate on or archive"
  [ ! -e "$item/worker-gate-report.md" ] || fail "a gate child ran for a tree at the base"
  [ ! -e "$item/worker-tail-report.md" ] || fail "a tail ran for a tree at the base"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "the item was not closed"
}
case_run_blockedItemIsEscalatedWithItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # a child that reports success and commits nothing: the run blocks the item for a reason that is not a
  # failed review, and the reason must reach the tracker in the same pass — the state that holds it is
  # rewritten wholesale by the next run (issue #174)
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is blocked"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "a blocked item is marked as awaiting a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the block's reason is named in one comment"
  assert_contains "$log" "base commit" "the comment carries the reason the run blocked it"
  assert_contains "$log" "fix/issue-21-" "and the branch that carries the attempt"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
  assert_eq "agent/needs-decision" "$(jq -r '.items[0].escalatedLabel // ""' "$(state_file "$p")")" \
    "the run records the label its own escalation wrote"
}
# The block's two tracker writes are the only thing that makes a blocked item found again, and both were
# swallowed: measured 2026-10-23T11:38Z, item #260 of a real run ended `blocked` with `escalatedLabel: ""` while
# its six neighbours carried `agent/needs-decision` and no comment at all was posted — the run's own account and
# the tracker diverged silently, and the decision cap never counted it (issue #279). A write that failed is a fact
# of the run, so the run records it with the item and its report names the item nobody can find on the tracker.
case_run_aFailedEscalationWriteIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  # The escalation's own label write fails the way a socket does, on every attempt. `pick` adds the in-progress
  # mark and the unpick removes it, so the decision label is the only write this names — the one the block needs
  # most, because an item with no decision label is an item no reader of the tracker knows a question about.
  export GH_STUB_TRANSIENT_FAIL="--add-label agent/needs-decision"
  export GH_STUB_TRANSIENT_TIMES=99
  export GH_STUB_TRANSIENT_STATE="$d/transient-count"
  export ISSUES_GH_RETRY_DELAYS="0 0 0"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  unset GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
  state=$(state_file "$p")
  assert_eq "blocked" "$(jq -r '.items[0].result' "$state")" "the item is still recorded blocked"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" "the run claims no label it did not write"
  assert_eq "escalate" "$(jq -r '(.items[0].labelFailures // []) | join(" ")' "$state")" \
    "the write the tracker refused is recorded with the item"
  assert_contains "$out" "set #21's tracker state by hand" "the report names the item whose escalation was not written"
  assert_contains "$out" "could not write escalate" "and says which write the tracker refused"
}
# The other half of the same block: the escalation lands and the in-progress mark cannot be taken off, so the
# tracker shows an item being worked while nothing holds it. The run clears its own `in_progress` variable on that
# path, so no later step retries the write — the record is what a person acts on (issue #279).
case_run_aFailedUnpickIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\n: # this child leaves the tree exactly as it found it\n' > "$d/worker-action.sh"
  # Only the write that takes the mark off fails: `pick` adds the label in another call, so the item is worked
  # and marked exactly as usual before this write is refused.
  export GH_STUB_TRANSIENT_FAIL="--remove-label agent/in-progress"
  export GH_STUB_TRANSIENT_TIMES=99
  export GH_STUB_TRANSIENT_STATE="$d/transient-count"
  export ISSUES_GH_RETRY_DELAYS="0 0 0"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  unset GH_STUB_TRANSIENT_FAIL GH_STUB_TRANSIENT_TIMES GH_STUB_TRANSIENT_STATE ISSUES_GH_RETRY_DELAYS
  state=$(state_file "$p")
  assert_eq "agent/needs-decision" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "the escalation itself was written"
  assert_eq "unpick" "$(jq -r '(.items[0].labelFailures // []) | join(" ")' "$state")" \
    "the write the tracker refused is recorded with the item"
  assert_contains "$out" "set #21's tracker state by hand" "the report names the item whose mark was not cleared"
  assert_contains "$out" "could not write unpick" "and says which write the tracker refused"
}
case_run_childStartsInTheProjectRoot() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p logs prompt
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  logs=$(grep '^cwd:' "$PI_STUB_LOG" || true)
  [ -n "$logs" ] || fail "no child invocation was recorded"
  # Both children were started in the project, not in the worktree: a fresh process resolves the project's
  # own policy at the directory it is started in, and the worktree lies inside that directory.
  assert_eq "" "$(printf '%s\n' "$logs" | grep -vxF "cwd: $p" || true)" \
    "every child was started in the project root"
  # …and the tree it is told to change is the worktree, by path, which is what keeps the work off the
  # project's own tree.
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "$p/.pi/worktrees/loop" "the worker prompt names its change root"
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  assert_contains "$(cat "$prompt")" "$p/.pi/worktrees/loop" "the reviewer prompt names its change root"
}
case_run_childReportsWhileItWaits() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A child that says nothing while it works is the normal case, not the exception: print mode writes only the
  # final assistant text, so `pick #N` used to be followed by silence for the whole item and a working child
  # was indistinguishable from a hung one. The wait itself therefore has to report.
  #
  # A child that is merely *slow* proves it, and a blocked one does not: the first version of this case held the
  # stub on a fifo, and whenever a suite was killed before the case released the writer, the stub and the run it
  # blocked outlived the suite and held the caller's stdout open — the suite then hung instead of reporting
  # (measured 2026-10-20: four orphaned runs in one worktree, and a suite stalled at this case twice). A sleep
  # needs no second process to rendezvous with.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\nsleep 3\n' > "$d/slow-child.sh"
  out=$(PI_STUB_ACTION="$d/slow-child.sh" LOOP_PROGRESS_SECONDS=1 \
    run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  # The child worked for seconds and printed nothing until it exited: every line below is the run's own.
  assert_contains "$out" "loop: worker-prompt started" "the wait is announced when the child starts"
  assert_contains "$out" "loop: worker-prompt running" "the wait reports while the child cannot"
  assert_contains "$out" "changed file(s)" "what it reports is read from the worktree"
  assert_contains "$out" "loop: worker-prompt finished in" "and the end is reported"
  assert_contains "$out" "exit 0" "with the child's own exit status"
}
# The wait's granularity, not the child's speed (issue #259): the poll that watches for the child's completion record
# slept a whole second, and the heartbeat subshell the wait is joined through slept one as well, so a child that
# answered at once still cost the run 1–2 s of pure sleep — and one run case drives up to three children. Measured
# 2026-10-22 on the item: a copy of the engine whose `sleep 1` became `sleep 0.05` ran
# `run#recordsAFailedReviewOnTheBranch` in 9 s instead of 15 s, i.e. 40 % of that case was the sleep.
case_run_theWaitEndsWhenTheChildDoes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p stamp t0 t1 ms exit_line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The worker answers at once, and the 0.15 s floor is what makes the reading about the wait: without it a stub that
  # lost the race against the parent's first `[ -e ]` would let a one-second poll pass.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 0.15 ;; esac'
  # Every console line is stamped as it arrives: the transcript carries no clock, and timing the whole item would mix
  # the wait's sleep with the engine's own work — the item's bound is the sleep, not the work.
  stamp="$d/stamped.log"
  {
    while IFS= read -r line; do
      printf '%s\t%s\n' "$(date +%s%N)" "$line"
    done < <( run_loop "$p" --items 1 --minutes 90 --review off 2>&1; printf 'RUN-EXIT %s\n' "$?" )
  } > "$stamp"
  exit_line=$(sed -n 's/^[0-9]*\tRUN-EXIT \(.*\)$/\1/p' "$stamp")
  assert_eq "0" "$exit_line" "the run itself finished cleanly (its console is in $stamp)"
  read -r t0 t1 < <(awk -F'\t' '
    /loop: worker-prompt started/ { if (s == "") s = $1 }
    /loop: worker-prompt finished in/ { e = $1 }
    END { print s + 0, e + 0 }' "$stamp")
  [ "$t0" -gt 0 ] && [ "$t1" -gt "$t0" ] ||
    fail "the wait's start and its end were not both announced (console in $stamp)"
  ms=$(( (t1 - t0) / 1000000 ))
  # 900 ms is the bound the wait must stay inside and not the child's own 150 ms: the second the wait may not spend
  # is what this case is about, and the margin on either side is the difference between a fraction of a second and a
  # whole one.
  [ "$ms" -lt 900 ] || fail "the run took ${ms} ms to notice a worker that answered in 150 ms: the wait's granularity is not below a second (issue #259; console in $stamp)"
  printf 'the wait for a 150 ms child cost %s ms\n' "$ms"
}
# The heartbeat counts elapsed seconds, not wake-ups (issue #259): lowering the poll's granularity without this would
# have made `LOOP_PROGRESS_SECONDS` mean "this many looks" — a line every 1.5 s for a configured 30 once the poll was
# 0.05 s — so the interval is read as seconds lived and the case pins that it still prints one line per interval.
case_run_theProgressLineKeepsItsInterval() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out n
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 4 ;; esac'
  out=$(LOOP_PROGRESS_SECONDS=2 run_loop "$p" --items 1 --minutes 90 --review off 2>&1) \
    || fail "the run itself failed"
  n=$(printf '%s\n' "$out" | grep -c '^loop: worker-prompt running' || true)
  # A band and not a number: where in the second the child starts decides whether the line at its own last interval
  # is still printed, and the heartbeat's wake can land either side of it. One line per look would be dozens.
  [ "$n" -ge 1 ] && [ "$n" -le 3 ] ||
    fail "the progress line does not keep the configured 2 s interval: ${n} running line(s) for a 4 s child — $out"
  printf '%s running line(s) for a 4 s child at a 2 s interval\n' "$n"
}
# The console named neither the pre-screen nor any view into the run: measured 2026-10-20, the pre-screen of the
# real backlog is a 53 s call (`tools/loop/prescreen.sh --dry-run --json`, 84 records over 188 items) that reached
# the terminal only after it returned, two runs of that day were interrupted by hand inside that window, and
# nothing on the console said where a person could look meanwhile (issue #191). The header therefore names the
# step that follows it, the state directory, and the command that shows what the run is doing.
case_run_headerNamesTheLiveView() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1) || fail "the run itself failed"
  assert_contains "$out" "state.sh show" "the header names the command that shows the run's progress"
  assert_contains "$out" ".pi/issue-loop" "the header names the state directory"
  assert_contains "$out" "pre-screen" "the header names the step that runs next"
  assert_contains "$out" "not instant" "and says that step does not return at once"
}
# The pre-screen's own text has to reach the terminal *while* the call runs and not after it returns, and the
# same bytes have to stay where a path can read them afterwards. Both halves are measured against a stand-in
# *pre-screen* — one line, a 3 s hold, a second line — because that shape is the only one that separates
# streaming from capture-and-replay: the console must carry the first line while the stand-in holds and must not
# carry the second, and the kept text must carry both once the run is over (issue #191). Holding the issue
# listing instead left the run's own phase line as the only mid-flight evidence, which a capture-and-replay would
# also print.
#
# The reading *waits* for that first line instead of taking it at an instant fixed before the run can have
# reached it (issue #287, measured 2026-10-24): the run compiles the issue tooling's Java core, writes its state
# and counts the open decisions before it calls the pre-screen — the compile alone is 4.1 s on a cold host, and
# the phase line lands 0.628–0.760 s in even when it is warm — so the `sleep 1.5` this case used to sample at read
# an empty console when the case ran alone and, on a loaded host, a console holding only the header. Both readings
# reported the host's own start-up cost as a red case, on an engine that had printed the line. The wait has a
# bound of its own (30 s), so a phase whose text never reaches the console still fails here — the mutation
# record `34.1` is what keeps that half honest — and so does one that is replayed after the call returns,
# because the moment the first line is read then already carries the line the stand-in had not printed yet (that
# shape is exercised by a hand probe rather than by a record, because the harness's one-line substitution cannot
# restructure the pipeline into a capture; the probe's reading is kept as `replay-probe.log` beside this
# change's evidence).
case_run_prescreenAnnouncesItselfBeforeItReturns() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p log pid out tools p2 rc
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The copy is of the whole `tools` tree, not of `tools/loop`: `lib.sh` sources `../issues/lib.sh`, and an
  # engine beside no tooling dies in its own first line instead of reaching the pre-screen.
  tools="$d/tools"
  cp -r "$(dirname "$LOOP_ENGINE")" "$tools"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'printf "pre-screen: first record\\n"\n'
    printf 'sleep 3\n'
    printf 'printf "pre-screen: second record\\n"\n'
  } > "$tools/loop/prescreen.sh"
  log="$d/console.log"
  ( LOOP_ENGINE="$tools/loop" run_loop "$p" --items 1 --minutes 90 --review off ) > "$log" 2>&1 &
  pid=$!
  # Wait for the stand-in's own first line: it is printed after the phase line the run writes before the call and
  # while the call still runs, so it is the earliest a reader can tell streamed from replayed — and waiting for it
  # is independent of how long the run's own start-up took (the comment above).
  out=""
  for _ in $(seq 600); do
    out=$(cat "$log")
    case "$out" in *'pre-screen: first record'*) break ;; esac
    sleep 0.05
  done
  assert_contains "$out" "loop: pre-screen" "the phase is announced on the console"
  assert_contains "$out" "started" "as started, while the pre-screen is still running"
  assert_matches "$out" '^loop: pre-screen · [0-9]+(m[0-9]{2})?s · started — .*prescreen\.log$' \
    "and its start line names the file that keeps the text"
  assert_contains "$out" "pre-screen: first record" \
    "the pre-screen's own first line reaches the console while the call runs"
  assert_not_contains "$out" "pre-screen: second record" \
    "and the line it has not printed yet does not: the text is streamed, not replayed"
  wait "$pid" || fail "the run itself failed"
  out=$(cat "$log")
  assert_contains "$out" "pre-screen: second record" "the rest of it reaches the console too"
  assert_contains "$out" "finished" "and the end of the phase is printed with it"
  # The kept bytes: a path that reads the state directory afterwards sees what the terminal saw.
  assert_contains "$(cat "$(dirname "$(state_file "$p")")/prescreen.log")" "pre-screen: first record" \
    "the pre-screen's text is kept in the state directory"
  assert_contains "$(cat "$(dirname "$(state_file "$p")")/prescreen.log")" "pre-screen: second record" \
    "the whole of it, not only its first line"
  # The status the run decides on is the pre-screen's own and not the stream's: a stand-in pre-screen that fails
  # with 7 has to leave the run with 7 too, which is what `pipefail` on the pipeline buys. Without it the pipeline
  # would report the `tee`'s 0 and the run would walk past a pre-screen that never answered.
  p2=$(new_project)
  printf '#!/usr/bin/env bash\nprintf "pre-screen: a stand-in that fails\\n"\nexit 7\n' > "$tools/loop/prescreen.sh"
  out=$( LOOP_ENGINE="$tools/loop" run_loop "$p2" --items 1 --minutes 90 --review off 2>&1 )
  rc=$?
  assert_eq "7" "$rc" "the run's exit status is the pre-screen's, not the stream's"
}
# Silence never exceeds a bounded interval, and outside a child the run's own boundaries are what bound it: the
# run prints one line where the pre-screen starts and ends, where the worktree comes ready, where the item is
# picked, where the gate's evidence is read and where the item's work is committed (issue #191). One format
# with an elapsed field, one line per crossing, and terminal output only — a line that leaked into the state
# file or into the report would make a heartbeated run a different run from a quiet one.
case_run_everyPhaseBoundaryIsPrinted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out sf report
  d=$(scratch); p=$(new_project)
  out=$(run_one_item "$p" "$d" --review off 2>&1) || fail "the run failed"
  assert_line_count "$out" '^loop: pre-screen · [0-9]+(m[0-9]{2})?s · ' 2 "the pre-screen is announced and reported"
  assert_line_count "$out" '^loop: worktree · [0-9]+(m[0-9]{2})?s · ' 1 "the worktree coming ready"
  assert_line_count "$out" '^loop: item · [0-9]+(m[0-9]{2})?s · ' 1 "the item being picked"
  # The item's line is the live view the item was filed for, so its second half is asserted as well: the phase and
  # the elapsed field alone stay green if the report path is dropped from `run.sh:728`, and the one artifact an
  # operator is told to tail while the item is worked stops being named (issue #191, review round 2, mutation
  # 34.5).
  assert_matches "$out" '^loop: item · [0-9]+(m[0-9]{2})?s · picked #[0-9]+ — its report is written to .*/worker-report\.md$' \
    "the item's line names the report a person can read while the item is worked"
  assert_line_count "$out" '^loop: gate · [0-9]+(m[0-9]{2})?s · ' 1 "the gate's evidence being read"
  assert_line_count "$out" '^loop: commit · [0-9]+(m[0-9]{2})?s · ' 1 "the item's work being committed"
  sf=$(state_file "$p")
  assert_not_contains "$(cat "$sf")" "loop: " "no progress line is written to the state file"
  report=$(run_report "$p")
  assert_not_contains "$report" "loop: " "and none is carried into the report's text"
}
# A child that never returns used to be waited for with no bound at all: the run's deadline is consulted
# between items, so a hung gate could spend the whole budget inside one `wait` (measured 2026-10-19: item
# #126's worker phase ran 83 min that way, issue #203). The bound the run gives it is not one constant for every
# item (issue #663): an item owes a red gate round and a green one, and one gate round of a `tools/loop/**` item
# measured 971 s over 23 suites on 2026-10-26 — 957 s + 233 s + 972 s of gate and 542 s of phases, i.e. 2 704 s
# against the 2 700 s constant, so the child was ended 8 s after its green `gate-summary.xml` was written. #664
# and #666 ended the same way. The case holds both halves: what the profile records is not below that
# measurement, and the run gives the child what the gate owes rather than the floor — three dry runs, because the
# bound is printed in the header before anything is started.
case_run_theChildCapIsNeverBelowWhatOneItemsGateOwes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out cap owes
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  owes=$(sed -n 's/^LOOP_ITEM_GATE_SECONDS=//p' "$LOOP_CONF")
  [ -n "$owes" ] ||
    fail "the profile records no LOOP_ITEM_GATE_SECONDS: what one item's gate owes is not a recorded number, so the child's bound cannot follow it"
  case "$owes" in ''|*[!0-9]*) fail "LOOP_ITEM_GATE_SECONDS is not a number: $owes" ;; esac
  # The measurement the number is derived from, as one floor: two gate rounds (957 s red + 972 s green), one
  # focused falsification suite (233 s) and the phases beside them (542 s).
  [ "$owes" -ge 2704 ] ||
    fail "LOOP_ITEM_GATE_SECONDS=$owes is below the 2704 s one item measured on 2026-10-26: the profile would record a bound its own item outlives"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1) || fail "the run itself failed"
  cap=$(printf '%s\n' "$out" | sed -n 's/.*child-max-seconds=\([0-9][0-9]*\).*/\1/p' | head -1)
  [ -n "$cap" ] || fail "the run's header names no child-max-seconds: $out"
  [ "$cap" -ge "$owes" ] ||
    fail "the child's bound ($cap s) is below what one item's gate owes ($owes s): a child ended inside its own item's cost is a green change the run pays for and discards"
  # …and the bound follows the gate rather than the floor, which is the half a single constant cannot answer: a
  # one-minute floor under an hour of gate gives the child the hour.
  conf="$d/follows.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=60/' \
      -e 's/^LOOP_ITEM_GATE_SECONDS=.*/LOOP_ITEM_GATE_SECONDS=3600/' "$LOOP_CONF" > "$conf"
  p=$(new_project)
  out=$( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1 ) ||
    fail "the run itself failed"
  cap=$(printf '%s\n' "$out" | sed -n 's/.*child-max-seconds=\([0-9][0-9]*\).*/\1/p' | head -1)
  assert_eq "3600" "$cap" "the child is given what the gate owes, not the floor under it"
  # …and a project that records no gate cost keeps its floor, so the derivation invents no bound for a tree whose
  # gate costs nothing.
  conf="$d/floor.conf"
  sed -e 's/^LOOP_CHILD_MAX_SECONDS=.*/LOOP_CHILD_MAX_SECONDS=1200/' \
      -e 's/^LOOP_ITEM_GATE_SECONDS=.*/LOOP_ITEM_GATE_SECONDS=/' "$LOOP_CONF" > "$conf"
  p=$(new_project)
  out=$( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off --dry-run 2>&1 ) ||
    fail "the run itself failed"
  cap=$(printf '%s\n' "$out" | sed -n 's/.*child-max-seconds=\([0-9][0-9]*\).*/\1/p' | head -1)
  assert_eq "1200" "$cap" "a profile with no gate cost keeps the floor a child may run"
}
