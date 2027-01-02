#!/usr/bin/env bash
# The cases of group `run`, chunk 10 — the last chunk, where a new `run#` case goes.
#
# Cut from `run-9.sh` and `run-1.sh` when both crossed the 1 200 lines the chunk rule holds a case file to, and given
# `run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree` when the rebase of #1496's and #1507's cases left `run-9.sh`
# past that bound again.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source.
loop_shell_cases() {
  printf '%s\n' 'run#aConflictedRequestAtTheBoundaryIsRecorded'
  printf '%s\n' 'run#aVanishedWriterEndsTheWait'
  printf '%s\n' 'run#aChangeTheBaseCarriesIsNotOverwrittenFromTheTree'
  printf '%s\n' 'run#aChangeTheBaseCarriesIsWorkedNotSkipped'
  printf '%s\n' 'run#aBoundEndedItemsBranchIsContinuedByTheNextStart'
  printf '%s\n' 'run#aChangeEmptiedUnderTheRunIsNamed'
  printf '%s\n' 'run#aConflictedRequestIsNotCounted'
  printf '%s\n' 'run#theContinuationIsHandedWhatItsFirstWorkerConcluded'
  printf '%s\n' 'run#aWorkerThatLeftNoConclusionsIsReported'
  printf '%s\n' 'run#thePatchCarriesOnlyWhatTheItemWrote'
  printf '%s\n' 'run#aParkedSubmodulePatchCarriesAStagedNewFile'
  printf '%s\n' 'run#aCancelledBaseRunIsNotARedBase'
  printf '%s\n' 'run#aRedBaseNamesTheCauseItRead'
  printf '%s\n' 'run#aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart'
}
case_run_aBoundEndedItemsBranchIsContinuedByTheNextStart() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/state-item.sh tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/pi-child-events.sh tools/tooling.json
  # A bound that ends an item whose child left its work behind ends the item `cut` and the class it carries is
  # `resumable` (issue #1759): `commit-interrupted` wrote the tree to the item's branch under a `Loop-Interrupted:`
  # commit, so the branch is where the work is and the successor continues on it instead of re-cutting from the
  # base and paying the same bound on the same item again. The first half asserts the class and the branch; the
  # second half pins the contract the other way — a start handed no attempt still sets the branch aside, because
  # the verb infers nothing and the arm is what decides (worktree-arm.sh).
  local d p conf fifo pid i status out tree base started branch slug aside attempt_sha
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The first child's work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo. The child archives nothing, so the commit the run takes for it is the run's own
  # record of the tree and the branch reads `interrupted`.
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    printf "half-applied\\n" > half-applied.txt\n'
    printf '    printf "unfinished edit\\n" >> tools/tooling.json\n'
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out1" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the first run never reached its child: $(cat "$d/out1")"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the first run was still waiting after 90 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $(cat "$d/out1")"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item a bound ended is recorded cut"
  assert_eq "resumable" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "and its class says the branch the bound left is one the successor continues (issue #1759)"
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the first run left no branch for the item"
  slug=${branch#fix/issue-21-}
  attempt_sha=$(git -C "$p" rev-parse "refs/heads/$branch")
  [ "$attempt_sha" != "$base" ] || fail "the branch the bound left carries no commit of the run's own"
  assert_contains "$(git -C "$p" log -1 --format='%B' "refs/heads/$branch")" "Loop-Interrupted:" \
    "the branch carries the run's own marked commit, which is the state the class names"

  # The second run. The child writes what it was handed before it blocks, which is the assertion: the branch it
  # stands on and the tree it is standing in.
  started="$d/started.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    { git rev-parse HEAD; git rev-parse --abbrev-ref HEAD; git status --porcelain; } > "%s"\n' "$started"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action-2.sh"
  export PI_STUB_ACTION="$d/worker-action-2.sh"
  rm -f "$fifo.ready"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off --reset-worktree > "$d/out2" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the second run never reached its child: $(cat "$d/out2")"
  exec 8<> "$fifo"
  for i in $(seq 1 900); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the second run was still waiting after 90 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "the run that resumed the item is not a failed run: $(cat "$d/out2")"
  [ -f "$started" ] || fail "the worker of the resumed item never started"
  assert_contains "$(cat "$d/out2")" "the attempt is continued on its own branch" \
    "the successor's start continues the branch the bound left instead of re-cutting from the base"
  assert_eq "$branch" "$(head -2 "$started" | tail -1)" "and the worker stands on the item's own branch"
  assert_eq "$attempt_sha" "$(head -1 "$started")" \
    "the tree is that branch's head, not the base a re-cut would have stood on"
  assert_eq "0" "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*' | grep -c . || true)" \
    "and no attempt was set aside: the branch the work is on is the one the item keeps"
  [ -f "$tree/half-applied.txt" ] \
    || fail "the work the bound stopped is not in the tree the successor starts in: $(cat "$started")"
  assert_contains "$(cat "$tree/tools/tooling.json")" "unfinished edit" "and neither is the tracked half"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "starts on the work a child an earlier run ended at a bound left" \
    "the kept patch is still applied onto the branch the successor continues"

  # The other side of the contract: the verb infers nothing, so a start handed no attempt still sets the branch
  # aside and cuts fresh. The tree the run left is cleaned the way `--reset-worktree` cleans it, because this half
  # asks the branch question and not the dirt one.
  git -C "$tree" reset -q --hard
  git -C "$tree" clean -qfd
  out=$(run_worktree "$p" start-item 21 "$slug" 2>&1) || true
  assert_contains "$out" "fresh — the previous attempt was set aside" \
    "a start handed no attempt still sets the resumable branch aside rather than continuing it"
  aside=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*' | head -1)
  [ -n "$aside" ] || fail "the bare start set nothing aside, so the attempt was continued without being asked for"
  return 0
}


case_run_aConflictedRequestAtTheBoundaryIsRecorded() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prescreen.sh tools/loop/prescreen-arm.sh tools/loop/run.sh tools/loop/state.sh tools/loop/state-queue.sh tools/loop/state-readers.sh tools/loop/state-run.sh tools/loop/state-item.sh tools/loop/state-common.sh tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/loop/gate-arm.sh tools/loop/report-arm.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/events.tsv tools/loop/phases.tsv tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh
  # A standing request the base moved under reads CONFLICTING at the item boundary. The boundary records it with its
  # number and head, and leaves a mergeable request alone.
  local d p origin out status f record
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base"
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
  assert_eq "2" "$(jq -r '.items | length' "$f")" "the boundary let the run work the second item: $(cat "$out")"
  assert_eq "42" "$(jq -r 'select(.kind == "pr-conflicted") | .number' "$record" | tail -1)" \
    "the boundary records the conflicting request's number"
  assert_eq "fix/issue-99-standing" "$(jq -r 'select(.kind == "pr-conflicted") | .head' "$record" | tail -1)" \
    "the boundary records the conflicting request's head"
  assert_eq "CONFLICTING" "$(jq -r 'select(.kind == "pr-conflicted") | .mergeable' "$record" | tail -1)" \
    "the record names the state the boundary read"
  assert_eq "" "$(jq -r 'select(.kind == "pr-conflicted" and .number == 41) | .number' "$record")" \
    "the mergeable request is not recorded as conflicted"
  assert_eq "0" "$status" "the run ended on its own budget rather than the conflicted request"
}
case_run_aVanishedWriterEndsTheWait() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out report state pgid
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # An hour of child clock, so only the writer's own liveness can end this wait: every other clock the wait reads
  # is out of reach of a case.
  conf="$d/loop.conf"
  conf_with_child_cap 3600 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=3600' "$conf" || fail "this case could not lengthen the child cap in loop.conf"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  export SLOW_FIFO="$fifo" SLOW_PGID="$d/child.pgid"
  # The child writes down the process group `set -m` made of the run's own subshell — the subshell *is* the writer
  # of the completion record, and its group is the only handle on it a case has — and then blocks on the fifo. The
  # case kills that group while the child is still working, so the writer dies before the record is written: that is
  # the shape a killed session leaves, and it is not the child's own exit. Only the change child blocks; the gate
  # child and the tail are answered at once, which is the shape `stub_per_item_worker` already gives a case.
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    printf "%s\n" "$(ps -o pgid= -p $$ | tr -d " ")" > "$SLOW_PGID"
    : > "$SLOW_FIFO.ready"
    read -r _ < "$SLOW_FIFO" || true
'
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the stub child never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  wait_for_stub_child "$d/child.pgid" || true
  [ -e "$d/child.pgid" ] || fail "the stub child never recorded the group it was started in"
  pgid=$(tr -cd '0-9' < "$d/child.pgid")
  [ -n "$pgid" ] || fail "the stub child wrote no process group"
  kill -KILL -- -"$pgid" 2>/dev/null || fail "this case could not kill the group the child's writer lives in"
  # 60 s is a bound on this case, not on the run: the wait looks once a second and a pid bash has reaped answers
  # `kill -0` with nothing, so the run ends itself a second or two after its writer died.
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s after the writer of its child's record was killed"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a wait the run itself ended is not a failed run"
  assert_contains "$out" "loop: worker-prompt finished in" "the wait is reported as finished, not abandoned"
  assert_contains "$out" "exit 124" "with the timeout's own status, distinct from a child's failure"
  state=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child whose writer vanished"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child's writer" \
    "the transcript names the writer that vanished as the reason the wait ended"
  assert_contains "$(cat "$report")" "vanished before it wrote its completion record" \
    "and says what it was gone before doing"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "an item whose child's writer vanished is recorded cut, not blocked (issue #790)"
  assert_contains "$(jq -r '.items[0].note' "$state")" "vanished before it wrote its completion record" \
    "and the reason on the item names the vanished writer"
  # The run ended this child, so the mechanism is the bound and not a finding about the item (issue #786): the
  # item is left for the next run, and the next run's pre-screen is what takes it up again.
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "a vanished writer is a bound the run enforced, not a refusal of the change"
  assert_eq "" "$(jq -r '.items[0].escalatedLabel // ""' "$state")" \
    "and is not escalated as a decision, because a bound asks nobody a question"
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for an item whose writer vanished"
}

# A change the base already carries is never replaced from a working tree (issue #1453): the copy-in arm refuses to
# overwrite the committed directory, and the restore arm refuses over a live copy and names both paths.
case_run_aChangeTheBaseCarriesIsNotOverwrittenFromTheTree() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status d conf
  p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  # The base carries the change: it is committed, so the worktree cut from the base holds it before any copy-in.
  git -C "$p" add -f openspec/changes >/dev/null 2>&1 &&
    git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
      commit -qm 'the prepared change, committed' >/dev/null 2>&1 ||
    fail "could not commit the change on the base"
  # Only now is the tree's version marked: anything copied over the base's copy shows up in the worktree.
  printf '%s\n' 'TREES-OWN-VERSION' >> "$p/openspec/changes/add-prepared-change/proposal.md"
  init_state "$p" 31 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change 2>&1); status=$?
  assert_eq "0" "$status" "a change the base carries starts instead of refusing (#1873): $out"
  assert_contains "$out" "the base already carries" "and the start says where the plan came from"
  # What the old refusal protected still holds: the working tree's copy is *not* written over the base's. The tree's
  # version carries a marker the base's does not, so a copy-in would be visible in the worktree.
  [ -f "$w/openspec/changes/add-prepared-change/proposal.md" ] || fail "the worktree lost the plan it was cut from"
  if grep -q 'TREES-OWN-VERSION' "$w/openspec/changes/add-prepared-change/proposal.md"; then
    fail "the working tree's copy was written over the change the base carries"
  fi

  # The restore arm refuses over a live copy the tree already carries too, and names both paths.
  d=$(scratch); conf="$d/restore.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-demo" "$p/openspec/changes/demo"
  out=$( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_restore "$2" demo' \
      _ "$LOOP_ENGINE" "$p" 2>&1 ); status=$?
  assert_eq "1" "$status" "the restore refuses to replace the tree's copy: $out"
  assert_contains "$out" "openspec/changes/demo" "the refusal names the live copy"
  assert_contains "$out" "openspec/changes/archive/2026-01-01-demo" "and the archived copy it would move"
}

# A run does not end when an item names a change the base already carries (issue #1772): `start-item`'s copy-in
# arm refuses to replace the committed directory (issue #1453), and that refusal is the item's own, not the run's
# — the item is recorded skipped and the next candidate is taken, instead of the whole run stopping after the
# start as it did for #1358's `the-factory-measures-itself`.
case_run_aChangeTheBaseCarriesIsWorkedNotSkipped() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/prescreen.sh tools/loop/prescreen-arm.sh tools/loop/run.sh tools/loop/state.sh tools/loop/state-queue.sh tools/loop/state-readers.sh tools/loop/state-run.sh tools/loop/state-item.sh tools/loop/state-common.sh tools/loop/worktree.sh tools/loop/worktree-arm.sh tools/loop/gate-arm.sh tools/loop/report-arm.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/events.tsv tools/loop/phases.tsv tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/gh tools/check-change-readiness.sh
  local d p out status f
  d=$(scratch); p=$(new_project)
  mkdir -p "$d/fixture"
  cp -R "$(scenario two)/." "$d/fixture/"
  # The first item is filed as a tier-B item whose change a person prepared — and that change is committed on the
  # base, so the worktree the run cuts from the base already holds it. Until #1873 that was a refusal and the item was
  # recorded `skipped (already on the base)`, which reads as finished work; nine items sat in that state on
  # 2026-12-31. A *live* change in the base is a plan nobody has worked, so the item is worked — an item whose work
  # did land is marked `settled` by the pre-screen's archive arm and never reaches this start at all.
  jq -c 'map(if .number == 21
             then .body = "<!-- tier: b -->\n<!-- change: add-prepared-change -->\n\n- **Anchor** ℹ: `tools/tooling.json`."
             else . end)' "$d/fixture/issues.json" > "$d/fixture/issues.new" &&
    mv "$d/fixture/issues.new" "$d/fixture/issues.json" || fail "could not shape the tier-B item"
  export GH_STUB_DIR="$d/fixture" GH_STUB_REPO="$p" GH_STUB_RECORD="$d/gh.log"
  : > "$GH_STUB_RECORD"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  tier_b_change "$p" add-prepared-change
  git -C "$p" add -f openspec/changes >/dev/null 2>&1 &&
    git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
      commit -qm 'the prepared change, committed' >/dev/null 2>&1 ||
    fail "could not commit the prepared change on the base"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "0" "$status" "the run is not refused for one item's prepared change: $out"
  assert_not_contains "$out" "the item could not be started" \
    "nor does the plan's presence on the base end the run: $out"
  assert_eq "0" "$(jq -r '[.items[] | select(.issue == 21 and .result == "skipped")] | length' "$f")" \
    "the item whose change the base carries is worked, not recorded as skipped work"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 22)] | length' "$f")" \
    "and the run still takes the next candidate"
  return 0
}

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

case_run_aConflictedRequestIsNotCounted() {
  # files: tools/loop/loop.conf tools/loop/state.sh tools/loop/state-queue.sh tools/loop/state-common.sh tools/loop/core/ tools/issues/tests/fixtures/gh
  local st d out status
  st=$(new_project)
  init_state "$st" 3 90
  printf '%s' '[{"issue":21},{"issue":22}]' | run_state "$st" queue >/dev/null
  d=$(scratch)
  export GH_STUB_DIR="$d"
  # One CONFLICTING, one UNKNOWN and one MERGEABLE request: the conflicting one is excluded, so two remain below the
  # ceiling of three and item 21 starts.
  printf '%s' '[{"number":201,"mergeable":"CONFLICTING"},{"number":202,"mergeable":"UNKNOWN"},{"number":203,"mergeable":"MERGEABLE"}]' \
    > "$d/prs.json"
  status=0
  out=$(run_state "$st" tick --in-flight-max 3 2>/dev/null) || status=$?
  assert_eq "0" "$status" "the tick refused a count below the ceiling: $out"
  assert_eq "21" "$out" "the conflicting request does not count, so two open requests stay below the ceiling of three"
  # UNKNOWN is not a conflict: one CONFLICTING and one UNKNOWN count one, and a ceiling of one stops the run.
  printf '%s' '[{"number":201,"mergeable":"CONFLICTING"},{"number":202,"mergeable":"UNKNOWN"}]' > "$d/prs.json"
  status=0
  out=$(run_state "$st" tick --in-flight-max 1 2>&1) || status=$?
  assert_eq "3" "$status" "the tick stops at a ceiling the UNKNOWN request reaches"
  assert_contains "$out" "1 pull request awaiting a merge, the ceiling is 1" \
    "the UNKNOWN request is counted, not treated as a conflict"
  assert_contains "$out" "LOOP_MAX_IN_FLIGHT" "and names the figure it compared"
}
case_run_thePatchCarriesOnlyWhatTheItemWrote() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out patch report
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The worker writes its own untracked file and outlasts the 2 s cap, so the run ends it and `keep_leftovers` records
  # the tree. The change the run copied into the worktree is live untracked too, and is not the item's work.
  stub_per_item_worker "$d" 'VERDICT: PASS' 'VERDICT: PASS' '
    printf "the work the item did\n" > half-applied.txt
    sleep 30'
  export LOOP_CONF="$conf"
  out=$(LOOP_SLOT_CATEGORIES= run_loop "$p" --items 1 --minutes 90 --review off 2>&1)
  patch="$p/.pi/issue-loop/items/31/leftover-from-killed-run.patch"
  report="$p/.pi/issue-loop/items/31/worker-report.md"
  [ -f "$patch" ] || fail "the work a cap-ended child left was not kept as a patch (transcript: $(cat "$report" 2>/dev/null)): $out"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch carries the untracked file the item wrote"
  assert_not_contains "$(cat "$patch")" "+++ b/openspec/changes/add-prepared-change/" \
    "and does not carry the change the item was handed, which it did not write"
  assert_contains "$(cat "$patch")" \
    '# left out 4 path(s) the item itself copied in: openspec/changes/add-prepared-change' \
    "the patch names that path and says how many paths it left out"
  return 0
}
case_run_aParkedSubmodulePatchCarriesAStagedNewFile() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # The parked record of a dirty submodule is taken against the module's `HEAD` (issue #1864): a child stages its work
  # inside the module, `git diff` reads the working tree against the index and so carries none of it, and the `?? `
  # sweep carries no `A ` row either — so #1787 was archived, and closed, on a patch its own staged test was missing
  # from. The kept worktree below is the state a previous run leaves: the module's new file staged, one file still
  # untracked, and one leftover beside the module so the start reads the tree as a leftover at all.
  local d p conf wt sub out patch
  # The worktree the engine parks is slot 1's — `$LOOP_WORKTREE` — unless the calling session carries `LOOP_SLOT`, which
  # a slot child of a live run does, and then the engine parks `.pi/worktrees/item-<n>` instead: the case prepared the
  # kept worktree below and the parking step looked elsewhere (measured 2027-01-01 on a worker session started at slot 2).
  unset LOOP_SLOT
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  wt="$p/.pi/worktrees/loop"
  git -C "$p" worktree add -q --detach "$wt" main >/dev/null 2>&1 || fail "could not make the kept worktree"
  submodule_in_worktree "$wt" "$SUB_SECOND"
  sub="$wt/app/src/main/cpp/libosmscout"
  printf 'the test the child staged\n' > "$sub/ChargingStationFeatureTest.cpp"
  git -C "$sub" add ChargingStationFeatureTest.cpp >/dev/null 2>&1 ||
    fail "could not stage the new file in the module"
  printf 'notes the child left untracked\n' > "$sub/notes.txt"
  # The marker names the item the leftovers belong to, so the patch lands beside that item and its name is the one the
  # event carries.
  mkdir -p "$wt/.pi"
  printf 'fix/issue-1787-charging-station\n' > "$wt/.pi/loop-branch"
  printf 'left behind\n' > "$wt/left-behind.txt"
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  conf="$d/loop.conf"; conf_with_child_cap 5 "$conf"
  stub_success "$d"
  export LOOP_CONF="$conf" LOOP_WORKTREE="$wt"
  init_state "$p" 1 90
  out=$(LOOP_SLOT_CATEGORIES= run_loop "$p" --items 1 --minutes 1 --review off 2>&1) || true
  patch="$p/.pi/issue-loop/items/1787/submodule-app_src_main_cpp_libosmscout.patch"
  [ -f "$patch" ] || fail "the module's work was not parked as a patch (transcript: $out)"
  assert_contains "$(cat "$patch")" 'new file mode' \
    "the parked patch carries the new file the child staged"
  assert_contains "$(cat "$patch")" 'ChargingStationFeatureTest.cpp' \
    "and names the file it carries"
  [ -f "$p/.pi/issue-loop/items/1787/submodule-app_src_main_cpp_libosmscout-files/notes.txt" ] ||
    fail "the file the module still reports untracked is not copied beside the patch (transcript: $out)"
  return 0
}
case_run_aCancelledBaseRunIsNotARedBase() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  stub_success "$d"
  # A superseded pipeline answers `cancelled`: it holds no opinion on the base, so the run notes the reading it
  # did not apply and goes on to its queue instead of stopping at exit 3.
  printf '#!/usr/bin/env bash\nprintf "cancelled\\n"\n' > "$d/base-ci.sh"
  chmod +x "$d/base-ci.sh" || fail "could not write the base-CI stub"
  export LOOP_BASE_CI_CMD="bash $d/base-ci.sh"
  out=$(run_loop "$p" --items 0 --minutes 90 --review off 2>&1); status=$?
  assert_eq "0" "$status" "a cancelled base run is not a red base: the run starts"
  assert_contains "$out" "answered 'cancelled' — the base's own reading is not applied" \
    "and the run notes the reading it did not apply"
  assert_not_contains "$out" "the base's own CI is red" "the cancelled reading is not a red base"
  # A failed pipeline still refuses the start.
  p=$(new_project)
  printf '#!/usr/bin/env bash\nprintf "failure\\n"\n' > "$d/base-ci.sh"
  out=$(run_loop "$p" --items 0 --minutes 90 --review off 2>&1); status=$?
  assert_eq "3" "$status" "a failed base run still stops the run"
  assert_contains "$out" "the base's CI answered failure" "and emits the red-base reading it refused"
  return 0
}
case_run_aRedBaseNamesTheCauseItRead() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/loop/events.tsv tools/pi-child-events.sh tools/tooling.json
  # A red base names the reading and the cause the profile's own command read (issue #1934): the reading is one word,
  # so a refusal carrying the word alone leaves every reader to re-derive the failing job, step or test from the
  # pipeline log. The cause rides in the refusal and in the `base-ci-red` event. The key is the profile's, so a red
  # base with no cause command named refuses exactly as it did before.
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  stub_success "$d"
  printf '#!/usr/bin/env bash\nprintf "failure\\n"\n' > "$d/base-ci.sh"
  printf '#!/usr/bin/env bash\nprintf "Build Debug APK / Run unit tests\\n"\n' > "$d/base-ci-cause.sh"
  chmod +x "$d/base-ci.sh" "$d/base-ci-cause.sh" || fail "could not write the base-CI stubs"
  export LOOP_BASE_CI_CMD="bash $d/base-ci.sh"
  export LOOP_BASE_CI_CAUSE_CMD="bash $d/base-ci-cause.sh"
  out=$(run_loop "$p" --items 0 --minutes 90 --review off 2>&1); status=$?
  assert_eq "3" "$status" "a red base still stops the run"
  assert_contains "$out" "the base's CI answered failure" "and names the reading it refused"
  assert_contains "$out" "Build Debug APK / Run unit tests" "and names the cause beside it"
  # The key is the profile's: with no cause command the refusal names nothing it did not read.
  unset LOOP_BASE_CI_CAUSE_CMD
  p=$(new_project)
  out=$(run_loop "$p" --items 0 --minutes 90 --review off 2>&1); status=$?
  assert_eq "3" "$status" "the refusal is unchanged with no cause command"
  assert_not_contains "$out" "Build Debug APK / Run unit tests" "and names nothing it did not read"
  return 0
}
case_run_aStagedIndexThatDisagreesWithHEADIsNamedAtTheStart() {
  # files: tools/loop/events.tsv tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # A staged difference at the start is never the run's own, because the run stages only inside its worktrees
  # (issue #1815). A fixture tree with one staged deletion stops the start by name and prints the count, and a
  # clean tree still starts.
  local d p out status f reason
  d=$(scratch); p=$(new_project)
  printf 'a tracked file\n' > "$p/notes.txt"
  printf 'one\n' > "$p/a.txt"; printf 'two\n' > "$p/b.txt"; printf 'three\n' > "$p/c.txt"
  git -C "$p" add notes.txt a.txt b.txt c.txt >/dev/null 2>&1 &&
    git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
      commit -qm 'files to stage deletions of' >/dev/null 2>&1 &&
    git -C "$p" push -q origin main >/dev/null 2>&1 ||
    fail "could not commit the tracked files in the fixture"
  git -C "$p" rm -q notes.txt >/dev/null 2>&1 || fail "could not stage the deletion"
  stub_success "$d"

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  f=$(state_file "$p")
  assert_eq "5" "$status" "a run whose index disagrees with HEAD is refused"
  assert_contains "$out" "index disagrees with HEAD" "the refusal names the staged index"
  assert_contains "$out" "1 staged path(s)" "and prints the count"
  assert_contains "$out" "notes.txt" "and the path a person repairs"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  assert_contains "$reason" "index disagrees with HEAD" "the reason is recorded, so the report can say why"
  assert_eq "0" "$(jq -r '.queue | length' "$f")" "the pre-screen was not paid for"
  assert_eq "0" "$(jq -r '.items | length' "$f")" "and no item was started"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"

  git -C "$p" restore --source=HEAD --staged --worktree notes.txt >/dev/null 2>&1 ||
    fail "could not restore the staged deletion"
  git -C "$p" rm -q a.txt b.txt c.txt notes.txt >/dev/null 2>&1 || fail "could not stage four deletions"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "four staged paths are refused too"
  assert_contains "$out" "4 staged path(s)" "the refusal prints the total count"
  assert_contains "$out" "a.txt b.txt c.txt" "and names the first three paths a person repairs"
  assert_not_contains "$out" "a.txt b.txt c.txt notes.txt" "and no more than three paths"
  git -C "$p" restore --source=HEAD --staged --worktree . >/dev/null 2>&1 ||
    fail "could not restore the staged deletions"
  out=$(run_loop "$p" --items 0 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "a clean tree still starts"
  assert_contains "$out" "nothing eligible" "the start reaches the queue on a clean tree"
  assert_not_contains "$out" "index disagrees with HEAD" "and names no staged index"
  return 0
}
