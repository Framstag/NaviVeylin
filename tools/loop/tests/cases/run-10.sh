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
  init_state "$p" 31 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change 2>&1); status=$?
  [ "$status" -ne 0 ] || fail "the copy-in replaced a change the base already carries"
  assert_contains "$out" "refusing to replace" "the refusal says which rule it keeps"
  assert_contains "$out" "HEAD:openspec/changes/add-prepared-change" "and names the base's copy"
  assert_contains "$out" "$p/openspec/changes/add-prepared-change" "and the working tree's copy"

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

