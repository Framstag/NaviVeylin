#!/usr/bin/env bash
# The cases of group `labels`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'labels#verdictToLabelMatrix'
  printf '%s\n' 'labels#holdCarriesItsReason'
  printf '%s\n' 'labels#trapRemovesInProgressOnSignal'
  printf '%s\n' 'labels#neverWritesReservedLabel'
  printf '%s\n' 'labels#writesOnlyBetweenChildren'
  printf '%s\n' 'labels#closeRemovesTheDecisionLabel'
  printf '%s\n' 'labels#closeRemovesTheShapingLabel'
  printf '%s\n' 'labels#closeNamesTheSettledTransition'
  printf '%s\n' 'labels#closeRefusesACommitTheBaseDoesNotCarry'
  printf '%s\n' 'labels#aCommitOnlyTheLocalBaseCarriesIsRefused'
  printf '%s\n' 'labels#reconcileWithdrawsAStaleInFlightLabel'
  printf '%s\n' 'labels#reconcileRestoresALabelTheRecordRequires'
  printf '%s\n' 'labels#reconcileLeavesTheOtherLabelsAlone'
}

case_labels_reconcileWithdrawsAStaleInFlightLabel() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  # The tracker carries the in-progress label on #21 — the state a run that was killed between its two
  # writes leaves behind — and the record names the item as in flight.
  cp -r "$(scenario one)" "$d/fixture" || fail "could not copy the fixture"
  jq 'map(if .number == 21 then .labels += [{"name":"agent/in-progress"}] else . end)' \
    "$d/fixture/issues.json" > "$d/fixture/issues.new" || fail "could not extend the fixture"
  mv "$d/fixture/issues.new" "$d/fixture/issues.json"
  export GH_STUB_DIR; GH_STUB_DIR="$d/fixture"
  mkdir -p "$p/.pi/issue-loop"
  printf '%s\n' '{"run":{"started":1},"projection":{"21":{"inFlight":"yes","awaiting":"none","at":"1970-01-01T00:00:00Z"}}}' \
    > "$p/.pi/issue-loop/run.json"
  # The run that claimed the step is gone and this one adopted nothing, so the claim is withdrawn —
  # through the issue tooling's own write path, one write, and the label goes with it.
  log="$d/gh-reconcile.log"; : > "$log"; export GH_STUB_RECORD="$log"
  out=$(run_labels "$p" reconcile --issue 21 --withdraw-in-flight 2>&1); status=$?
  [ "$status" -eq 0 ] || fail "reconcile exited $status: $out"
  assert_contains "$(cat "$log")" "--remove-label agent/in-progress" "the stale in-flight label is withdrawn through update.sh"
  assert_eq "1" "$(grep -c 'issue edit' "$log")" "and the repair is one write"
}

case_labels_reconcileRestoresALabelTheRecordRequires() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  mkdir -p "$p/.pi/issue-loop"
  printf '%s\n' '{"run":{"started":1},"projection":{"21":{"inFlight":"yes","awaiting":"none","at":"1970-01-01T00:00:00Z"}}}' \
    > "$p/.pi/issue-loop/run.json"
  log="$d/gh-reconcile.log"; : > "$log"; export GH_STUB_RECORD="$log"
  out=$(run_labels "$p" reconcile --issue 21 2>&1); status=$?
  [ "$status" -eq 0 ] || fail "reconcile exited $status: $out"
  assert_contains "$(cat "$log")" "--add-label agent/in-progress" "the label the record implies is restored through update.sh"
  # The transition is the other half of the rule: `pick` writes the record's entry before it writes the
  # label, so a crash between the two leaves a record the next reconcile repairs rather than a label the
  # record never knew about.
  run_labels "$p" pick 21 >/dev/null 2>&1 || fail "pick failed"
  assert_eq "yes" "$(jq -r '.projection["21"].inFlight // "missing"' "$p/.pi/issue-loop/run.json")" \
    "the transition wrote the projection before the label"
  assert_eq "none" "$(jq -r '.projection["21"].awaiting // "missing"' "$p/.pi/issue-loop/run.json")" \
    "and named what it awaits — nothing"
}

case_labels_reconcileLeavesTheOtherLabelsAlone() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  # The item carries labels the loop does not write as state — a priority and the shaping label — and the
  # record implies the in-progress label and nothing else.
  cp -r "$(scenario one)" "$d/fixture" || fail "could not copy the fixture"
  jq 'map(if .number == 21 then .labels += [{"name":"prio/p2"},{"name":"agent/needs-shaping"}] else . end)' \
    "$d/fixture/issues.json" > "$d/fixture/issues.new" || fail "could not extend the fixture"
  mv "$d/fixture/issues.new" "$d/fixture/issues.json"
  export GH_STUB_DIR; GH_STUB_DIR="$d/fixture"
  mkdir -p "$p/.pi/issue-loop"
  printf '%s\n' '{"run":{"started":1},"projection":{"21":{"inFlight":"yes","awaiting":"none","at":"1970-01-01T00:00:00Z"}}}' \
    > "$p/.pi/issue-loop/run.json"
  # Reconciliation writes the difference over the labels the loop writes as state alone, so the one write
  # adds the implied label and removes nothing: the item's other labels are a person's.
  log="$d/gh-reconcile.log"; : > "$log"; export GH_STUB_RECORD="$log"
  out=$(run_labels "$p" reconcile --issue 21 2>&1); status=$?
  [ "$status" -eq 0 ] || fail "reconcile exited $status: $out"
  assert_contains "$(cat "$log")" "--add-label agent/in-progress" "the label the record implies is added"
  assert_eq "0" "$(grep -c -- '--remove-label' "$log" || true)" "and no label outside the implied set is touched"
  case "$(cat "$log")" in
    *needs-shaping*|*--status*) fail "reconciliation wrote outside the labels the loop writes as state" ;;
  esac
}

case_labels_verdictToLabelMatrix() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)

  check_labels() { # check_labels <verdict> <expected added> <expected removed>
    local verdict="$1" want_add="$2" want_remove="$3" log="$d/gh-$1.log"
    : > "$log"; export GH_STUB_RECORD="$log"
    out=$(run_labels "$p" "$verdict" 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
    status=$?
    [ "$status" -eq 0 ] || fail "$verdict: labels.sh exited $status: $out"
    local got_add got_remove
    got_add=$(grep 'issue edit' "$log" | grep -o -- '--add-label [a-z/-]*' | sed 's/--add-label //' | sort | paste -sd' ' -)
    got_remove=$(grep 'issue edit' "$log" | grep -o -- '--remove-label [a-z/-]*' | sed 's/--remove-label //' | sort | paste -sd' ' -)
    assert_eq "$want_add" "$got_add" "$verdict: the labels it adds"
    assert_eq "$want_remove" "$got_remove" "$verdict: the labels it removes"
  }

  # The fixture item carries `status/open`, and a verdict that sets a state replaces it: the matrix names the
  # displaced label, so a verdict that only ever added one would leave two states on the item and fail here.
  check_labels pick "agent/in-progress" ""
  check_labels unpick "" "agent/in-progress"
  # The three the profile's `roles.shapingVerdicts` names also take the shaping label (capability `shaping-inbox`),
  # in the same write. `needs-diagnosis` is not one of them (#738): it states a question, so it keeps the decision
  # label and writes no shaping label.
  check_labels unspecifiable "agent/needs-shaping status/on-hold" "status/open"
  check_labels too-wide "agent/needs-shaping status/on-hold" "status/open"
  check_labels not-spec-shaped "agent/needs-shaping status/on-hold" "status/open"
  check_labels needs-target "status/on-hold" "status/open"
  check_labels needs-device "agent/needs-device status/on-hold" "status/open"
  check_labels needs-decision "agent/needs-decision status/on-hold" "status/open"
  check_labels needs-diagnosis "agent/needs-decision status/on-hold" "status/open"

  # `stale` left the vocabulary with issue #682: the run escalates that skip instead of parking it, so the
  # label writer must refuse it rather than write a hold nobody can answer — an unrefused verdict is a row
  # that parks an item for good.
  log="$d/gh-stale.log"; : > "$log"; export GH_STUB_RECORD="$log"
  out=$(run_labels "$p" stale 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  assert_eq "2" "$status" "a stale verdict is refused as unknown: $out"
  assert_eq "0" "$(grep -c 'issue' "$log" || true)" "and the refusal writes nothing"

  log="$d/gh-close.log"; : > "$log"; export GH_STUB_RECORD="$log"
  run_labels "$p" close 21 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
    fail "close failed"
  out=$(cat "$log")
  assert_contains "$out" "--remove-label agent/in-progress" "close takes the in-progress label off"
  assert_contains "$out" "--add-label status/fixed-by" "close marks the item as fixed"
  assert_contains "$out" "--remove-label status/open" "and replaces the state the item carried"
  assert_eq "1" "$(grep -c 'issue comment' "$log")" "exactly one evidence comment"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "the item is closed"
}
case_labels_holdCarriesItsReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  log="$d/gh-hold.log"; : > "$log"; export GH_STUB_RECORD="$log"

  # A hold states no question, so it needs no decision label — but it needs its reason on the item (#192).
  # `stale` is not a hold any more (issue #682: the run escalates it instead), so the case names one that is.
  out=$(run_labels "$p" unspecifiable 21 2>&1); status=$?
  assert_eq "2" "$status" "a hold without a reason is refused as usage: $out"
  [ ! -s "$log" ] || fail "a refused hold wrote something: $(cat "$log")"

  run_labels "$p" unspecifiable 21 --reason "the cited path no longer exists" --evidence "base abc123, the tree" >/dev/null 2>&1 ||
    fail "a hold with reason and evidence failed"
  assert_eq "1" "$(grep -c 'issue comment' "$log" || true)" "exactly one comment carries the reason"
  assert_contains "$(cat "$log")" "the cited path no longer exists" "the comment names the reason"
  assert_contains "$(cat "$log")" "status/on-hold" "the state is still written"
  assert_eq "0" "$(grep -c 'needs-decision' "$log" || true)" "and no decision label is added for a hold"
  assert_eq "0" "$(grep -c 'issue close' "$log" || true)" "the item stays open"
}
case_labels_trapRemovesInProgressOnSignal() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first waited
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The case sends SIGTERM, not SIGINT: a non-interactive shell starts background jobs with SIGINT and
  # SIGQUIT ignored (POSIX), so a SIGINT to this job would be silently dropped and the case would prove
  # nothing. The run traps both signals identically, and the structural half of this case asserts the
  # SIGINT trap exists.
  assert_contains "$(grep -n 'INT' "$LOOP_ENGINE/run.sh" | grep -c 'on_signal')" "1" "the run traps SIGINT as well"
  block="$d/fifo"; mkfifo "$block"; export PI_STUB_WAIT="$block"
  # `--review off`: PI_STUB_WAIT blocks every child started while it is set, and this case needs one.
  core_ensure
  ( cd "$p" && exec bash "$LOOP_ENGINE/run.sh" --items 1 --minutes 90 --review off ) > "$d/run.log" 2>&1 &
  first=$!
  # The fifo is held **read-write** before anything can end the child (issue #259). The stub opens it for reading
  # only after it has written `$block.ready`, and the run's own trap ends the child within a twentieth of a second
  # of the signal — the poll that waits for the child is a fraction of a second now, so the child is gone long
  # before this case's own `sleep 0.2`. A release that opened the fifo for writing afterwards waited for a reader
  # that no longer existed, and the case hung the suite, and the gate behind it, for ever. `<>` opens a fifo
  # without a partner and never blocks, and the one line written through it is what a child still waiting reads.
  exec 8<> "$block"
  waited=0
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf '\n' >&8; wait "$first"; fail "the run never reached its child"; }

  kill -TERM "$first"
  sleep 0.2
  printf '\n' >&8
  wait "$first"
  unset PI_STUB_WAIT
  exec 8>&-

  assert_eq "1" "$(grep -c 'remove-label agent/in-progress' "$GH_STUB_RECORD" || true)" \
    "the interrupted item's in-progress label is removed exactly once"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the interrupted item is recorded blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "interrupted" "the reason is recorded"
  [ ! -d "$p/.pi/issue-loop/lock" ] || fail "the lock was left behind by the interrupted run"
  return 0
}
case_labels_neverWritesReservedLabel() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local hits count p out status
  # The engine's scripts, not this suite's test code: a fixture issue carries the label because that is what a
  # fixture *is* (an expectation), and the suite itself names the label. No code path of the loop can write it.
  hits=$(grep -rn 'agent/eligible' "$LOOP_PROJECT_ROOT/tools/loop/" --exclude-dir=tests --exclude='*.md' || true)
  count=$(printf '%s\n' "$hits" | grep -c . || true)
  assert_eq "1" "$count" "the authorisation label appears exactly once in the loop's scripts"
  assert_contains "$hits" 'LOOP_AUTHORISATION_LABEL' "and it is the read-side constant, not a write"
  assert_eq "0" "$(grep -rn 'eligible' "$LOOP_ENGINE/labels.sh" | grep -c 'add_labels=\|remove_labels=' || true)" \
    "no transition can produce the authorisation label"

  # and the tooling refuses it on every path, including the removal path the loop now uses
  p=$(new_project)
  core_ensure
  out=$( cd "$p" && bash "$LOOP_ISSUES_ENGINE/update.sh" 21 --remove-label agent/eligible 2>&1 ); status=$?
  assert_eq "3" "$status" "the tooling refuses to remove the reserved label"
  assert_contains "$out" "label-reserved" "with the reserved-label reason"
}
case_labels_writesOnlyBetweenChildren() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p before after n i b a
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  before=$(grep '^state-before:' "$PI_STUB_LOG" | awk '{print $2}')
  after=$(grep '^state-after:' "$PI_STUB_LOG" | awk '{print $2}')
  n=$(printf '%s\n' "$before" | grep -c . || true)
  [ "$n" -ge 2 ] || fail "the run did not start both children"
  i=1
  while [ "$i" -le "$n" ]; do
    b=$(printf '%s\n' "$before" | sed -n "${i}p")
    a=$(printf '%s\n' "$after" | sed -n "${i}p")
    assert_eq "$b" "$a" "the state changed while child $i was running"
    i=$((i + 1))
  done
  return 0
}
case_labels_closeRemovesTheDecisionLabel() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario decisions)
  log="$d/gh-close.log"; : > "$log"; export GH_STUB_RECORD="$log"
  run_labels "$p" close 41 --reason "the fixture cause" --evidence "the fixture evidence" >/dev/null 2>&1 ||
    fail "close failed"
  assert_contains "$(cat "$log")" "--remove-label agent/needs-decision" \
    "a closure takes the decision label off, so the item leaves the queue"
  assert_contains "$(cat "$log")" "--add-label status/fixed-by" "and marks the item as fixed"
}
case_labels_closeRemovesTheShapingLabel() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/issues/update.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario shaping)
  log="$d/gh-close-shaping.log"; : > "$log"; export GH_STUB_RECORD="$log"
  run_labels "$p" close 91 --reason "reshaped into children" --evidence "the four filed items" >/dev/null 2>&1 ||
    fail "the closure failed"
  assert_contains "$(grep 'issue edit' "$log")" "--remove-label agent/needs-shaping" \
    "the write that settles the item also takes the shaping label off"
  assert_contains "$(cat "$log")" "--add-label status/fixed-by" "and records the state it ended in"
}
case_labels_closeNamesTheSettledTransition() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p log out status
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario retired)
  log="$d/gh-close-retired.log"; : > "$log"; export GH_STUB_RECORD="$log"

  out=$(run_labels "$p" close 21 --reason "the fixture cause" --evidence "the fixture evidence" 2>&1); status=$?
  [ "$status" -eq 0 ] || fail "a closure over the other settled state was refused: $out"
  assert_contains "$(cat "$log")" "--add-label status/fixed-by" \
    "the closure records the settled state it means"
  assert_contains "$(cat "$log")" "--remove-label status/retired" \
    "and displaces the one it replaces, so the item carries one state"
  assert_contains "$out" "status/retired" \
    "the settled value the closure displaced is said out loud, so a reader of the call sees the claim that moved"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "the item is closed, not left half attempted"
}
case_labels_closeRefusesACommitTheBaseDoesNotCarry() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p log out status sha base_sha
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario retired)
  log="$d/gh-close-unlanded.log"; : > "$log"; export GH_STUB_RECORD="$log"

  # A commit the base does not carry: a branch of the throwaway tree, cut from the base and never merged.
  base_sha=$(git -C "$p" rev-parse main)
  git -C "$p" switch -q -c fix/issue-21-unlanded || fail "could not create the branch"
  printf 'a fix the base does not have\n' > "$p/FIX"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm 'a fix on a branch' >/dev/null 2>&1 ||
    fail "could not commit the fix on the branch"
  sha=$(git -C "$p" rev-parse HEAD)
  git -C "$p" switch -q main || fail "could not switch back to the base branch"

  out=$(run_labels "$p" close 21 --landed "$sha" --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
  status=$?
  assert_eq "3" "$status" "a closure whose commit the base does not carry is a policy refusal: $out"
  assert_contains "$out" "not-on-base" "the refusal names its reason"
  assert_contains "$out" "$sha" "and the commit the claim rests on"
  assert_contains "$out" "main" "and the base branch that does not carry it"
  [ ! -s "$log" ] || fail "a refused closure wrote to the tracker: $(cat "$log")"

  # A commit the base carries is the same call, accepted: the refusal is about the claim, not the path.
  : > "$log"
  out=$(run_labels "$p" close 21 --landed "$base_sha" --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
  status=$?
  assert_eq "0" "$status" "a closure on a commit the base carries is recorded: $out"
  assert_contains "$(grep 'issue edit' "$log" || true)" "--add-label status/fixed-by" "the settled state is recorded"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "and the item is closed"

  # `--landed` is the close verdict's own argument: another verdict claims no landing.
  out=$(run_labels "$p" pick 21 --landed "$base_sha" 2>&1); status=$?
  assert_eq "2" "$status" "a verdict that claims no landing refuses the flag as a usage error: $out"
}

# The loop's closure reads the base's remote-tracking ref where the tree carries one (#1816): the run's own
# landing is a merge into the local base and nothing pushes it (#1788), so a commit on `main` alone closed an
# item the remote never received (#1620, 2026-12-29). The refusal must land before the state write, as it does
# for a branch commit, so the item is not left settled on a fix the remote lacks.
case_labels_aCommitOnlyTheLocalBaseCarriesIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/labels.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p log out status published unpublished
  p=$(new_project); d=$(scratch)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario retired)
  log="$d/gh-close-unpublished.log"; : > "$log"; export GH_STUB_RECORD="$log"

  # The base's remote-tracking ref at the base commit, which is the state a run starts in: `run.sh` refuses a
  # base ahead of its remote (#739).
  published=$(git -C "$p" rev-parse main)
  git -C "$p" update-ref refs/remotes/origin/main "$published" || fail "could not publish the base's ref"
  # The landing the run made and never pushed: a commit on the local base alone (#1788).
  printf 'the adopted fix\n' > "$p/FIX"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm 'an adopted fix' >/dev/null 2>&1 ||
    fail "could not commit on the local base"
  unpublished=$(git -C "$p" rev-parse main)

  out=$(run_labels "$p" close 21 --landed "$unpublished" --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
  status=$?
  assert_eq "3" "$status" "a closure on a commit only the local base carries is a policy refusal: $out"
  assert_contains "$out" "not-on-base" "the refusal names its reason"
  assert_contains "$out" "origin/main" "and the ref the claim was read against"
  [ ! -s "$log" ] || fail "a refused closure wrote to the tracker: $(cat "$log")"

  # A commit the remote carries is the same call, accepted: the refusal is about the remote, not the path.
  : > "$log"
  out=$(run_labels "$p" close 21 --landed "$published" --reason "the fixture cause" --evidence "the fixture evidence" 2>&1)
  status=$?
  assert_eq "0" "$status" "a closure on a commit the remote carries is recorded: $out"
  assert_contains "$(grep 'issue edit' "$log" || true)" "--add-label status/fixed-by" "the settled state is recorded"
  assert_eq "1" "$(grep -c 'issue close' "$log")" "and the item is closed"
}
