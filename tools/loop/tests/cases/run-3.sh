# run-3 — the `run#` group's bodies 52.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# The tree a child the run ended left is kept — but it was only kept *in the tree*: 2026-10-25 the item whose gate
# hung was repaired by hand from `git status` and a diff, because the run recorded that the tree was dirty and
# wrote the diff nowhere, and the only repair it named was `--reset-worktree`. The patch is the record: the tracked
# change the child left and the untracked files beside it, written into the item's own evidence directory before the
# run moves on, and named in the transcript a reader of the blocked item is handed.
case_run_treeOfACapEndedChildIsKeptAsAPatch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree report patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The child's own work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo. The repo the case runs in is a throwaway, so appending to a tracked file costs
  # nothing and is what makes the patch's tracked half observable.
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
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started"
  fi
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $out"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work a child the cap ended left was not kept as a patch (transcript: $(cat "$report" 2>/dev/null))"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch carries the untracked file the child left"
  assert_contains "$(cat "$patch")" "unfinished edit" "and the tracked change it left"
  assert_contains "$(cat "$report")" "LOOP-LEFTOVERS: " "the transcript names the record a reader of the blocked item is handed"
  assert_contains "$(cat "$report")" "leftover-from-killed-run.patch" "with the file itself"
  # The record is persisted beside the transcript (issue #674): the run's own state names the patch, so the report
  # the run prints can point a caller at the work an ended child left without a reader having to find the item's
  # transcript first. `state.sh done --leftover` is what writes it, and the action list is where it is printed — on
  # the one line that names the item (issue #850): the cap is a bound the run enforces, so the item is the caller's
  # to resume and the patch it kept is part of that line, not a second entry saying a clock ended it.
  assert_eq "$patch" "$(jq -r '.items[0].leftover // ""' "$p/.pi/issue-loop/run.json")" \
    "the item's state record names the patch the ended child's work is kept in"
  assert_contains "$out" "resume #21" "and the report's action list names the item as the caller's to resume"
  assert_contains "$out" "leftover-from-killed-run.patch" "with the path the work it left is kept at"
  assert_not_contains "$out" "recover #21" \
    "and names it once, not again as work the run's clock ended — the cap is a bound the run ended it at (issue #850)"
  assert_eq "$(git -C "$tree" status --porcelain | grep -c 'half-applied.txt' || true)" "1" \
    "and the tree still carries what the child left, so the patch is a record beside it and not a replacement"
  return 0
}
# The patch a cap-ended child left was a record nobody read (issue #754). The run commits nothing the child did not
# claim, so the item's branch stood at the base and the next run started the item from zero — 44 kept patches the
# archive never looked at again, #791's 7728 lines among them. The resume input is the patch itself, applied on the
# branch `start-item` cuts from the base and before a worker exists: the item is worked on what it had already done,
# and still nothing the child did not claim is committed.
case_run_aBoundEndedItemsKeptWorkIsResumedByTheNextStart() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base patch started
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The first child's work, half applied: an untracked file it never finished and an edit to a tracked one, written
  # before it blocks on the fifo — the shape `run#treeOfACapEndedChildIsKeptAsAPatch` measures as the patch.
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
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out1" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the first run never reached its child: $(cat "$d/out1")"
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the first run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "a child the run itself ended is not a failed run: $(cat "$d/out1")"
  [ -s "$patch" ] || fail "the first run kept no patch for the next attempt to resume from"
  # The second run. The tree the cap ended is discarded by the repair that names it (`--reset-worktree`), and the item is
  # started on a branch cut from the base — where the kept patch is applied, before a worker exists. The child writes
  # what it was handed before it blocks, which is the assertion: the tree, and the branch it is on.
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
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the second run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  assert_eq "0" "$status" "the run that resumed the item is not a failed run: $(cat "$d/out2")"
  [ -f "$started" ] || fail "the worker of the resumed item never started"
  assert_contains "$(cat "$started")" "half-applied.txt" \
    "the worker starts on the tree the kept patch was applied to — the untracked half of the earlier work is there"
  assert_contains "$(cat "$started")" "tools/tooling.json" "and so is the tracked half"
  assert_contains "$(cat "$started")" "fix/issue-21-" "on the item's branch, which is not the base"
  assert_eq "$base" "$(head -1 "$started")" \
    "and the branch still points at the base: the resumed work is applied, never committed"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "starts on the work a child an earlier run ended at a bound left" \
    "and the item's record carries the resume, so a reader of the attempt knows it began on earlier work"
  return 0
}
# The other half of the same step, and the case the owner's decision settled (issue #754): what a patch that does not
# apply does. Measured read-only on 2026-11-08: `git apply --check` on items/791 exits 1, on items/729 exits 1, and on
# items/16 exits 128 (`no valid patches in input`), so a resume path with no answer for those three is a path that
# strands the item. `--3way` is tried for a base that moved under the diff; when that also fails the tree is put back
# on the base — including the part `--3way` may already have staged — the item is worked from the base, and the
# non-apply is recorded in the item's note rather than discarded unrecorded.
case_run_aKeptPatchThatDoesNotApplyIsRecordedAndTheItemStartsFromTheBase() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/lib.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo pid i status out tree base patch started
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  tree="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  # A kept patch of the shape `keep_leftovers` writes, whose second half cannot apply: the file it creates is a patch
  # `git apply` takes, the hunk that follows matches no tree this base can produce. The first half is what proves the
  # undo — a step that only reported the failure would leave the created file for the worker to build on.
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  mkdir -p "$(dirname "$patch")" || fail "could not create the item's directory"
  {
    printf '# the work #21 left in %s\n' "$tree"
    printf '# tracked changes (staged and unstaged, against HEAD):\n'
    printf 'diff --git a/half-applied.txt b/half-applied.txt\n'
    printf -- '--- /dev/null\n'
    printf -- '+++ b/half-applied.txt\n'
    printf '@@ -0,0 +1 @@\n'
    printf '+half-applied\n'
    printf 'diff --git a/tools/tooling.json b/tools/tooling.json\n'
    printf -- '--- a/tools/tooling.json\n'
    printf -- '+++ b/tools/tooling.json\n'
    printf '@@ -1,2 +1,3 @@\n'
    printf ' a line this base does not have\n'
    printf '+unfinished edit\n'
    printf ' and neither does this one\n'
  } > "$patch"
  git -C "$tree" apply --check "$patch" >/dev/null 2>&1 &&
    fail "the patch this case calls non-applying would have applied"
  # The child writes what it was handed before it blocks, so the assertion is the tree the worker started on.
  started="$d/started.txt"
  {
    printf 'case "$1" in\n'
    printf '  worker*)\n'
    printf '    { git rev-parse HEAD; git status --porcelain; } > "%s"\n' "$started"
    printf '    ;;\n'
    printf 'esac\n'
  } > "$d/worker-action.sh"
  export PI_STUB_ACTION="$d/worker-action.sh"
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export LOOP_CONF="$conf" PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the run never reached its child: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 200); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting after 20 s on a child that outlasted its 2 s cap"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a patch that does not apply does not refuse the item: $out"
  [ -f "$started" ] || fail "no worker started, so the item was not workable from the base"
  # The tree the worker was handed is the base: nothing of the patch's first half was left behind, and nothing was
  # committed — the item started from where the run left the base, which is what the sentence in its note says.
  assert_eq "$base" "$(head -1 "$started")" "the worker starts on the base commit"
  assert_not_contains "$(cat "$started")" "half-applied.txt" \
    "and on the base tree — the half of the patch the 3-way apply had taken is undone, not left for the worker"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "does not apply to this base" \
    "the item's note records the non-apply instead of discarding it unrecorded"
  assert_contains "$out" "does not apply to this base" \
    "and the report a caller reads names it beside the item, so the base is named as the one it started from"
  return 0
}
# The same rule at the second commit site (issue #271, found by that change's round-1 review): a reviewer's refusal
# sends the same change to a rework worker, and the run commits that worker's tree at `end-item` there without
# reading its status either. A rework worker the cap ends leaves the tree in whatever state it was doing, exactly
# as the item's own worker does — and a refusal is not a licence to assert work nobody claimed — so the commit is
# skipped there too, the item is blocked with the round's own transcript, and the tree stays as the child left it.
# Measured 2026-10-23: the shipped requirement was universal while this call site was left as it stood.
case_run_treeOfACapEndedReworkOfARefusingRoundIsNotCommitted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf status out tree report files branch carried
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # Round 1's reviewer refuses the change, so the run starts the rework worker; that worker writes its
  # half-applied file and then outlasts the 2 s cap, which is the tree the run must not commit.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the demo scenario names no case
LOOP-BLOCKING: 1
VERDICT: FAIL' "case \"\$1\" in
  worker-prompt-round2.md)
    printf \"half-applied\\n\" > half-applied.txt
    sleep 30
    ;;
esac"
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1; status=$?
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a rework worker the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report-round2.md"
  [ -f "$report" ] || fail "the rework round kept no transcript of the child that was ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "the round's report carries the line that says the run ended the child"
  # The branch is the assertion: `end-item` would have committed the tree the ended rework worker left, on top of
  # whatever the item's own worker and the round's announcement already earned, and the half-applied file with it.
  assert_eq "0" "$(git -C "$tree" log --format=%H --name-only | grep -c 'half-applied.txt' || true)" \
    "the tree a rework worker the cap ended left behind is committed nowhere — the branch carries only what the item's own worker earned"
  files=$(git -C "$tree" status --porcelain)
  assert_contains "$files" "half-applied.txt" \
    "and the tree that worker left is kept as it left it, for the person who repairs it"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose rework worker was ended by the cap is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the mechanism the bound ended it with is kept beside the result"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "not committed" \
    "and the reason says the round's tree was not committed"
  # The branch is what a later run reads, so the cut of the rework is recorded there (issue #788): beside the round's
  # announcement and the refusal it answers, so nothing on the branch reads as a question its owner owes.
  branch=$(git -C "$tree" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the item's branch is gone: $(git -C "$tree" branch --list 'fix/issue-21-*')"
  carried=$(git -C "$tree" ls-tree -r --name-only "$branch")
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-round-1-rework-cut.md' || true)" \
    "the branch records the rework the run's own bound ended"
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-round-1-requested.md' || true)" \
    "beside the announcement, which stays: the round was asked and its refusal answered"
  # …and the refusal itself is on the branch (issue #975): the rework being cut withdraws neither the announcement
  # nor the answer the announcement got, so a later run reads a round that answered no rather than a silence.
  assert_eq "1" "$(printf '%s\n' "$carried" | grep -c 'review-failed-round-1.md' || true)" \
    "and the refusal the rework was repairing is recorded beside them both"
  assert_eq "rework-cut" "$(run_worktree "$p" branch-state 21 "$branch" 2>/dev/null | cut -f1)" \
    "so a later run reads the branch as a phase its next attempt resumes, not as a question it must ask"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" \
    "nothing is closed on a rework worker the run ended"
  # …and nothing else is written for it either (issue #788): the requirement's "nothing else is written for it" is
  # the clause a case that stops at the branch never observes, so the four lines the sibling case carries for the
  # same rule (`run#childPastItsTurnBoundIsCut`) are here too, and the cap's own count is read from the report the
  # state was written for rather than inferred from the label writes alone.
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision label is written for the rework a bound ended, so the cap's population does not grow"
  assert_eq "0" "$(grep -c 'status/on-hold' "$GH_STUB_RECORD" || true)" \
    "and the item is not parked on a hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "and no question is posted for it"
  out=$(run_report "$p")
  assert_contains "$out" "blocked 0 · cut 1" "the report counts the rework the bound ended as a cut, not as a block"
  assert_contains "$out" "cut short by the run's own bound: #21" \
    "and names it on the line the run's own bound owns"
  assert_contains "$out" "decisions the owner owes: none" \
    "and the report's decisions the owner owes do not hold it, so the cap's count for this state does not grow"
}
# `run_child` returns the child's status and nothing else, so the caller could not tell a child whose argv the
# adapter refused from a child that worked the item and failed. Measured 2026-10-20: every child of a run died
# in under 4 s with the same 35-byte answer (`Error: Unknown option: --mode json`), the run recorded the two
# items `blocked`, escalated both with `agent/needs-decision` and `status/on-hold`, and stopped on "two
# consecutive items ended blocked" 3 minutes into an 8 h budget — two questions nobody had asked, and two of
# the three decision slots the run had (issue #212). A child that ends non-zero, writes no verdict and leaves
# the tree at the base never read the item: that is the run's own fault, recorded once as its stop, and the
# item stays exactly as its owner set it.
case_run_childThatNeverStartedIsTheRunsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  # The retry budget is turned off here (issue #752): this case is about the stop the shape earns, and the
  # budgeted retry that now precedes it is the sibling cases' work. Zero is a project that records no retry.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child's own words and a non-zero status, with no report block and no change in the tree behind it —
  # which is the whole of what an adapter that refused its argv leaves. No action is installed, so nothing of
  # the item is touched.
  printf 'Error: Unknown option: --mode json\n' > "$d/child-says.txt"
  export PI_STUB_SAY="$d/child-says.txt" PI_STUB_EXIT=1
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  # A child that never started is not a failed run…
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  # …and not a failed item either: nothing about #21 was read, so nothing about #21 is recorded.
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  # What happened is named in the child's own words, and recorded once as the run's own stop.
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$out" "Error: Unknown option: --mode json" "and carries the child's own message"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "could not start" \
    "the stop is recorded, not only printed"
  # …and no refusal is invented for a child whose stream carries none (issue #828): the adapter refused this child's
  # argv, so the stream holds no `auto_retry_end` and the reason keeps the shape the base wrote.
  assert_not_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "refused by" \
    "and a stream with no refusal adds no refusal clause"
  # The item stays the owner's: no escalation, no hold, no comment about a question nobody asked.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
  assert_not_contains "$log" "status/on-hold" "and is not put on hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "nothing is written about it"
  assert_contains "$log" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
# The retry the never-started stop owes (issue #752). A refusal whose cause is outside the item — an adapter
# that refuses the child's argv, a provider that refuses every request — is not a verdict about the item, and
# the run used to read it as one about the whole window: the pair of them ended a 360-minute run 125 s in. The
# run now spends a recorded, capped retry on the class before it stops. This case stages the refusal-then-work
# shape: the first worker child leaves an empty answer and the tree at the base, the second does the item's work.
case_run_aChildThatNeverStartedIsRetriedBeforeTheRunStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  # The recorded delays are named in the retry line the run prints, so the case reads them back from there.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=3/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS="0 0 0"/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  export RETRY_DIR="$d"
  # The worker's answer is a file the stub prints after its action runs, so the action can leave the first
  # child with an empty answer and the second with the real one — the tree untouched, then the item's work.
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/worker-real-report.txt"
  export PI_STUB_REPORT_WORKER="$d/worker-report.txt"
  cat > "$d/worker-action.sh" <<'ACT'
case "$1" in
  worker-tail*|worker-gate*) ;;
  worker*)
    n=$(cat "$RETRY_DIR/count" 2>/dev/null || printf 0)
    n=$((n + 1)); printf '%s\n' "$n" > "$RETRY_DIR/count"
    if [ "$n" -eq 1 ]; then
      : > "$PI_STUB_REPORT_WORKER"
    else
      cp "$RETRY_DIR/worker-real-report.txt" "$PI_STUB_REPORT_WORKER"
      mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
      printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
      mkdir -p app/build/test-results/loop-gate
      printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
      cp app/build/test-results/loop-gate/TEST-demo.xml openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
      printf 'the fix\n' > demo-fix.txt
    fi ;;
esac
ACT
  export PI_STUB_ACTION="$d/worker-action.sh"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  # The run retries instead of stopping, and names the delay it waited and the key it read it from.
  assert_eq "0" "$status" "the run does not end on the refused child"
  assert_contains "$out" "waiting 0 s" "the retry names the delay it waited"
  assert_contains "$out" "LOOP_RETRY_MAX=3" "and the cap it read from loop.conf"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the worker child was started a second time"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 21 and .result == "done")] | length' "$sf")" \
    "and the retried child worked the item"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "no question about a transient refusal reaches the item"
}
# The other half (issue #752): the cap is a cap. A class that fails `LOOP_RETRY_MAX` times is an answer about the
# run, so the retries stop rather than loop, and the stop reason names the retries it spent and the keys it read.
case_run_theRetryCapIsSpentAndTheRunStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf conf
  d=$(scratch); p=$(new_project)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=2/' -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS="0 0"/' \
    "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child always refuses: the cap is what ends it, not a working child after it.
  printf 'Error: Unknown option: --mode json\n' > "$d/child-says.txt"
  export PI_STUB_SAY="$d/child-says.txt" PI_STUB_EXIT=1
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  assert_eq "3" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the run spent the two retries and started no fourth child"
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "LOOP_RETRY_MAX=2" "the stop names the cap it read"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$sf")" "LOOP_RETRY_DELAYS=0 0" "and the delays"
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
}
# The same fault with the status a provider leaves behind (issue #742). A child that exits 0 while every request it
# made was refused writes an answer of nothing: measured 2026-11-01T23:30:01Z, #739 and #740 each left a 0-byte
# `worker-report.md`, each had all four of its `turn_end` events on `stopReason: error`, and every request had been
# refused by the provider — yet the run recorded both with `piExit=0`, both as `blocked` on "reported success but the
# tree is still at the base commit", and escalated both with `agent/needs-decision` and `status/on-hold`: two
# questions no reviewer and no worker asked spent two of the ten decision slots the project records, and the run then
# stopped on two consecutive blocked items 125 s into a 360-minute budget. The status is not what separates the two
# kinds of child; the answer is: a tree at the base beside an answer that carries no closing verdict line is "no
# part of it was read" whatever status the child ended with.
case_run_aChildThatExitsZeroWithAnEmptyAnswerIsTheRunsFault() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log sf report reason conf
  d=$(scratch); p=$(new_project)
  # The retry budget is off here, like its sibling: this case is about the stop the shape earns (issue #752).
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child's status is the stub's own default 0 and its answer is empty: no report block, no words of its own and
  # no action in the tree behind it, which is the whole of what a provider that refuses every call leaves. Nothing is
  # installed, so nothing of the item is touched.
  unset PI_STUB_SAY PI_STUB_REPORT PI_STUB_REPORT_WORKER PI_STUB_REPORT_REVIEWER PI_STUB_EVENTS PI_STUB_ACTION
  export PI_STUB_EXIT=0
  # …and the refusal that produced the empty answer lives in the child's own event stream and nowhere else (issue
  # #828): the last request the provider would not answer — the provider and model it named, and the refusal it
  # returned. It is the shape `.pi/issue-loop/items/85/events.jsonl` ends on, and the run has to read it back out of
  # the stream, because the reason a person reads is where a refused provider must be told from a broken child.
  cat > "$d/refusal-events.jsonl" <<'JSONL'
{"type":"turn_end","message":{"role":"assistant","content":[],"provider":"ollama-cloud","model":"deepseek-v4.1-flash","stopReason":"error","errorMessage":"429: {\"message\":\"you (framstag) have reached your weekly usage limit\"}"},"toolResults":[]}
{"type":"auto_retry_end","success":false,"attempt":3,"finalError":"429: {\"message\":\"you (framstag) have reached your weekly usage limit\"}"}
JSONL
  export PI_STUB_EVENTS="$d/refusal-events.jsonl"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1); status=$?
  sf=$(state_file "$p")
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  # The shape this case is about is both halves at once: a child that ran and answered nothing. A run that started no
  # child at all is a different case (the host floor's), and this one must not pass by being that.
  assert_eq "1" "$(grep -c '^invocation' "$PI_STUB_LOG" || true)" "one child was started and it answered"
  assert_eq "0" "$(wc -c < "$report" 2>/dev/null || printf 0)" "the answer it left is empty"
  # A child that never read the item is not a failed run…
  assert_eq "0" "$status" "the run ends on its own stop, not with a child's failure"
  # …and not a failed item either: nothing about #21 was read, so nothing about #21 is recorded.
  assert_eq "0" "$(jq -r '.items | length' "$sf")" "the item is not recorded as a blocked one"
  # What happened is named as the run's own stop, and the stop carries the measurement that decided it — the empty
  # answer — instead of a status that says the child succeeded.
  assert_contains "$out" "could not start" "the stop says what did not happen"
  assert_contains "$reason" "could not start" "the stop is recorded, not only printed"
  assert_contains "$reason" "0 B" "and names the empty answer, not the status alone"
  # …and, because the empty answer was a refusal, the stop names the refusal too (issue #828). Without this a person
  # reading the record cannot tell a provider that refused every call from a child that broke — the reading that had
  # #85's own refusal taken for the item's failure, and that stops a run at its first refused child.
  assert_contains "$reason" "ollama-cloud/deepseek-v4.1-flash" \
    "the stop names the provider and model the answer was refused by"
  assert_contains "$reason" "weekly usage limit" "and quotes the refusal itself, so a refused provider reads as one"
  # The item stays the owner's: no escalation, no hold, no comment about a question nobody asked.
  log=$(cat "$GH_STUB_RECORD")
  assert_not_contains "$log" "agent/needs-decision" "an item nobody read is not escalated"
  assert_not_contains "$log" "status/on-hold" "and is not put on hold"
  assert_eq "0" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "nothing is written about it"
  assert_contains "$log" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
# The other half of that reading (issue #827): the same answer of nothing, on a branch that carries a commit. The
# silence was read as the item's own tree there only because the tree stood at the base; one commit further, the
# same 0-byte report fell through the whole gate phase — no round before the gate, no gate child, no tail — and reached
# the arm that names the item's diff. Measured 2026-11-07 (item #85 of the run 2026-11-07T19:53:44Z →
# 2026-11-08T02:35:28Z): `worker-report.md` = 0 B, the child's stream ending `auto_retry_end success=false`, the
# branch carrying a commit, and `.pi/issue-loop/run.json` recording `blocked` with "reported success but no archived
# change appears in the run's diff" — 0 review rounds, no gate step, while the run's other empty answer (#95) was its
# own stop. One silence, two readings, and the wrong one is the reason a person reads.
case_run_anEmptyAnswerOverACommitIsTheChangePhasesFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out f note branch
  d=$(scratch); p=$(new_project)
  # The retry budget is off: this case reads the shape the answer earns, not the retry above it (issue #752).
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child leaves half a change in its tree — a path, no archive, no gate result — and an answer of nothing. The
  # run commits what it finds, which is the branch #85's record was read off.
  cat > "$d/worker-action.sh" <<'ACT'
case "$1" in
  worker*) printf 'half a change\n' > half-a-change.txt ;;
esac
ACT
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_WORKER="$d/no-answer.txt"
  export PI_STUB_ACTION="$d/worker-action.sh"
  export PI_STUB_LOG="$d/pi.log"; : > "$PI_STUB_LOG"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # The shape is both halves at once: a child that answered nothing, and a tree the run committed. The sibling above
  # records no item at all for the same silence at the base, so a recorded item is what says this one is the commit.
  assert_eq "1" "$(jq -r '.items | length' "$f")" "the item is recorded, so the tree was not at the base this time"
  assert_eq "0" "$(wc -c < "$p/.pi/issue-loop/items/21/worker-report.md" 2>/dev/null || printf 0)" \
    "and the child's answer is still empty"
  branch=$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)' | head -1)
  [ -n "$branch" ] || fail "the run committed nothing, so this case did not stage a branch to read the reason off"
  assert_eq "half a change" "$(git -C "$p" show "$branch:half-a-change.txt" 2>/dev/null)" \
    "the branch carries the run's own commit of the child's tree"
  # The phase that would follow is not started on a report that says nothing, and the skip is not silent: the run says
  # so and the item's own steps record it.
  assert_eq "1" "$(grep -c 'prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the change child is the item's one child"
  assert_eq "0" "$(grep -c 'prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "no gate child is started on an answer that carries no diff marker"
  [ ! -e "$p/.pi/issue-loop/items/21/review-pre-gate.diff" ] ||
    fail "a round before the gate read a report that answered nothing"
  [ ! -e "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] ||
    fail "a tail ran for a change that never answered"
  assert_contains "$out" "the change child's answer is not an answer" "the run says what it did not do"
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "worker-answer") | .status] | join(",")' "$f")" \
    "the item's steps carry the reading as a failed phase"
  # The item is the phase's, and the reason a person reads names that phase instead of the item's diff.
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$f")
  assert_contains "$note" "the change worker" "the reason names the phase that answered nothing"
  assert_contains "$note" "wrote no answer" "and what it left"
  assert_not_contains "$note" "no archived change appears" \
    "not the item's diff, which claims the child reported success"
  assert_not_contains "$note" "still at the base commit" "nor a tree that committed nothing"
  assert_not_contains "$note" "could not start" "nor the run's own stop, which the empty tree earns"
  # A block is the item's and reaches its tracker, with the branch that carries the attempt.
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" "a blocked item is marked as awaiting a decision"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
# A change child that exits 0 and writes no line the run reads is asked **once more**, from the checkpoint prompt, before
# the item is blocked (issue #970). Measured 2026-11-18: item #892 spent 2 166 s and 6.29 Mtok, its `worker-report.md`
# was 0 B with status 0 while a finished diagnosis stood beside it as `evidence-diagnosis.md`, and the item blocked
# `child-failed` with no gate verdict — 5 of 18 archived items ended in that class. The retry is the same composition
# the checkpoint continuation renders, written to a name of its own (`worker-prompt-retry.md`), and the item records
# that it was asked twice: a phase that answers at the second asking decides the item as it always would.
case_run_aPhaseThatWroteNothingIsAskedOnceMore() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child's answer is an empty file and the retry writes the item's own answer into it: the stub prints the
  # file it is handed, so the action is what tells the two askings apart.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  export PI_STUB_REPORT_WORKER="$d/answer.txt"; : > "$PI_STUB_REPORT_WORKER"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/answered.txt"
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker-prompt-retry.md) printf 'the rest of the change\n' > half-a-change.txt; cp "$d/answered.txt" "$PI_STUB_REPORT_WORKER" ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  f=$(state_file "$p")
  # Exactly one relaunch: the change child, and the same phase asked once more under a name of its own.
  assert_eq "1" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the change child is started once"
  assert_eq "1" "$(grep -c '^prompt: worker-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "and the phase is asked once more when its answer carries no line the run reads"
  # The retry renders the checkpoint skeleton at a second site, so the placeholders a continuation is owed are owed
  # here too — and the ledger the first process read is exactly as absent from this new session's context (issue #1084).
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" "{{" \
    "every placeholder in the continuation's skeleton is filled at this second asking too"
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt-retry.md")" "$p/.pi/issue-loop/items/21/tool-result-ledger.tsv" \
    "and the retried phase is told the ledger of what its first process read, as the continuation is"
  [ -s "$p/.pi/issue-loop/items/21/worker-report-retry.md" ] || fail "the retry's own report was not written"
  assert_contains "$out" "wrote no line the run reads" "the run says what it read and what it is doing about it"
  # The item's record names the retry, beside the phase's other readings.
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "the item records the second asking"
  assert_contains "$(jq -r '[.steps[] | select(.name == "worker-answer-retry") | .note] | join(" | ")' "$f")" \
    "the phase was asked once more" "and says what the retry was spent on"
  # The answer that arrived decides the item: the first silence blocks nothing and asks nobody a question.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item is decided by the retried answer"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the verdict is the one the second asking wrote"
  note=$(jq -r '.items[0].note // ""' "$f")
  assert_not_contains "$note" "wrote no answer" "the silence is not carried into the item's reason"
  assert_not_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" \
    "no decision is asked for a silence the retry answered"
}
# The other half of the same rule (issue #970): a child the **run** ended is not asked again. `LOOP_CHILD_TIMEOUT` and a
# report carrying `LOOP-TIMEOUT` are the run's own bound, and retrying one would double a spend the run had already
# decided to stop (#224). The case stages the status the bound leaves, so the guard — and not the fixture — is what the
# assertion reads.
case_run_aChildTheRunEndedIsNotAskedAgain() {
  # files: tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # 124 is `LOOP_CHILD_TIMEOUT` (`tools/loop/lib.sh`): the status a child the run ended at one of its bounds returns,
  # and the one the guard above the retry reads.
  export PI_STUB_EXIT=124
  out=$(run_loop "$p" --items 1 --minutes 90 --review off 2>&1) || fail "the run itself failed"
  unset PI_STUB_EXIT
  f=$(state_file "$p")
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "a child the run ended is not asked again"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-answer-retry")] | length' "$f")" \
    "and the item records no retry it did not take"
  assert_not_contains "$out" "wrote no line the run reads" "the run does not offer to ask it again"
  # The bound is the item's class, exactly as it was before the retry existed.
  assert_eq "cut" "$(jq -r '.items[0].result' "$f")" "the item is still the run's cut"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // ""' "$f")" "with the run's own bound as its class"
}
# A phase's report is the phase's **answer**, not optional text beside it (issue #810). Measured 2026-11-06 on item
# #755: the gate child exited 0 and left a 0-byte `worker-gate-report.md`, so `tail_after_gate` found no `LOOP-GATE`
# line and started no tail, the item's final report stayed that empty file, and the outcome block — whose first three
# arms read a verdict the file does not carry — fell through to the arm that names the item's own tree: "reported
# success but no archived change appears in the run's diff", over a branch that carries a commit. The item's work was
# kept and its record named the wrong cause, and the run paid 11 m 49 s (#755's tracker text; the run's state record)
# for a phase that produced no evidence and no
# gate. The rule the review rounds already follow (#224) is asked of the phase here: an answer that is not complete
# is asked once more, and the second silence is that phase's failure — named as such, never read as the item's tree.
case_run_aPhaseThatAnswersNothingIsThatPhasesFailure() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child stops at the diff and leaves the work the run commits; the round that reads it passes; the gate
  # child then exits 0 with an answer of nothing at all, twice.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker-prompt.md) printf "the fix\n" > demo-fix.txt ;; worker-tail*) ;; esac'
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  f=$(state_file "$p")
  # The phase is asked once more, and the retry is the same prompt contract written to a name of its own.
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the phase that would run the gate is started"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "and is asked once more when its answer is not an answer"
  # The phase's own record says what happened, in the words of the reading rather than the exit status.
  assert_eq "fail" "$(jq -r '[.steps[] | select(.name == "worker-gate") | .status] | join(",")' "$f")" \
    "the phase is recorded failed although its child exited 0"
  assert_contains "$(jq -r '[.steps[] | select(.name == "worker-gate") | .note] | join(" | ")' "$f")" \
    "exit 0 and no report" "and its note names the reading, not the status"
  # The item is the phase's, and the reason a person reads names that phase instead of the item's own tree.
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$f")
  assert_contains "$note" "the gate worker" "the reason names the phase that answered nothing"
  assert_contains "$note" "wrote no report" "and what it left"
  assert_not_contains "$note" "no archived change appears" \
    "and never reads the silence as a missing archive in the item's tree"
  assert_not_contains "$note" "still at the base commit" "nor as a tree that committed nothing"
  # Nothing was archived, so nothing is closed and no tail is invented for a phase whose answer never arrived.
  [ ! -e "$p/.pi/issue-loop/items/21/worker-tail-report.md" ] || fail "a tail ran for a gate that never reported"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
  out=$(cat "$GH_STUB_RECORD")
  assert_contains "$out" "--remove-label agent/in-progress" "and the in-progress mark comes off again"
}
# An answer of 0 bytes is no answer wherever the tree stands (issue #882). Measured 2026-11-14: a continuation child
# exited 0 and wrote a 0-byte report over a tree that carried work, the run's only reading of an empty answer asked
# it while HEAD was still the base, so the retry budget was never spent — the item was recorded `blocked` and 14.5
# Mtok were lost. The empty answer now spends one retry of the same budget, and the item's record names the class
# `answer-empty` beside the step that spent it.
case_run_anEmptyAnswerOverWorkIsRetriedBeforeTheStop() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out conf
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The retry's delay is the case's cost and not its subject: the budget stays the project's own and the delay is
  # zero, so the retry is read at once.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_DELAYS=.*/LOOP_RETRY_DELAYS=0/' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_RETRY_DELAYS=0' "$conf" || printf 'LOOP_RETRY_DELAYS=0\n' >> "$conf"
  export LOOP_CONF="$conf"
  # The change child stops at the diff, the gate child runs the gate, and the tail child — the one whose report the
  # item is decided from — answers nothing the first time and writes the item's verdict the second.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS'
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-answer.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  cat >> "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker-tail*)
    if [ -e "$d/answered-once" ]; then cp "$d/tail-answer.txt" "\$PI_STUB_REPORT_TAIL"
    else : > "\$PI_STUB_REPORT_TAIL"; : > "$d/answered-once"; fi
    ;;
esac
ACTION
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")
  # The empty answer is retried once, and the run says which class spent the retry and what it was spent on.
  assert_contains "$out" "answered nothing (answer-empty, retry 1 of 3" \
    "the empty answer spends one retry of the recorded budget"
  assert_eq "2" "$(grep -c '^prompt: worker-tail-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the child that answered nothing is asked the same question again"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "answer-empty")] | length' "$f")" \
    "the item's record names the retry"
  assert_contains "$(jq -r '[.steps[] | select(.name == "answer-empty") | .note] | join(" | ")' "$f")" \
    "0-byte report" "and says what the retry was spent on"
  # The answer that arrived decides the item: the first silence blocks nothing and asks nobody a question.
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "the item is decided by the retried answer"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the verdict is the one the tail wrote"
  assert_not_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" \
    "no decision is asked for a silence the retry answered"
}
case_run_hostBelowTheFloorBlocksTheItemAndStops() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A floor no host reaches: what blocks the item is the reading, not this machine. The key is appended, because
  # `loop.conf` is sourced top to bottom — the last assignment wins — so the case does not depend on the tree it
  # runs against already carrying the key.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF"; printf 'LOOP_MIN_FREE_MIB=99999999\n'; } > "$conf"
  [ "$(tail -1 "$conf")" = 'LOOP_MIN_FREE_MIB=99999999' ] ||
    fail "this case could not raise the memory floor in loop.conf"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "a blocked item is not a failed run"
  # Nothing was started: the item is recorded before its first child exists, so there is no transcript and no
  # branch either.
  assert_eq "" "$(cat "$d/pi.log")" "no agent process is started on a host below the floor"
  [ ! -e "$p/.pi/issue-loop/items/21/worker-report.md" ] ||
    fail "the worker's transcript exists although no child was started"
  assert_eq "" "$(git -C "$p" branch --list 'fix/issue-*')" "a starved item creates no branch"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded blocked"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  printf '%s\n' "$note" | grep -qE 'the host has [0-9]+ MiB available' ||
    fail "the item's reason carries the measurement, not a claim: $note"
  assert_contains "$note" "below the recorded floor of 99999999 MiB" \
    "and the number the check compared it against"
  # The run stops on that measurement, and the stop is the run's own record as well as its printed line.
  assert_contains "$out" "stop: " "the run prints the stop it recorded"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "99999999" \
    "the recorded stop reason names the floor it was compared against"
  assert_eq "1" "$(jq -r '.items | length' "$(state_file "$p")")" "the run stopped instead of taking the next item"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_hostAboveTheFloorRunsTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The other direction of the same check, with a floor any host is above: an item on a host that can pay for it
  # runs exactly as before, and the header names the host it ran on.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF"; printf 'LOOP_MIN_FREE_MIB=0\n'; } > "$conf"
  [ "$(tail -1 "$conf")" = 'LOOP_MIN_FREE_MIB=0' ] || fail "this case could not lower the memory floor in loop.conf"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run failed"
  assert_contains "$out" "min-free-mib=0" "the header names the floor it compared against"
  printf '%s\n' "$out" | grep -q 'free-mib=[0-9]\+' ||
    fail "the header names the free memory beside the budget: $out"
  # The item is worked by its two worker-phase children — the gate child and the tail it starts — with the review off.
  assert_eq "2" "$(grep -c 'prompt:' "$d/pi.log" || true)" "the item's two children are started"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "an item above the floor runs as today"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "and closes through the same path"
}
case_run_hostWithoutTheReadingPasses() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A host that publishes no `MemAvailable`: the file the recorded key names does not exist. The floor is the
  # unreachable one of the first case, so the only thing that can let the item run is the missing reading — a
  # check that cannot be made is not a refusal, and the engine has to run in a container without procfs.
  conf="$d/loop.conf"
  { cat "$LOOP_CONF";
    printf 'LOOP_MEMINFO_PATH="%s"\n' "$d/no-such-meminfo";
    printf 'LOOP_MIN_FREE_MIB=99999999\n'; } > "$conf"
  grep -qxF "LOOP_MEMINFO_PATH=\"$d/no-such-meminfo\"" "$conf" ||
    fail "this case could not point the memory reading at an absent file"
  stub_success "$d"
  out=$( ( export LOOP_CONF="$conf"; run_loop "$p" --items 1 --minutes 90 --review off ) 2>&1 ) ||
    fail "the run failed"
  assert_contains "$out" "free-mib=unknown" "the header says the reading is unavailable instead of inventing one"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a host without the reading is not refused"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "and the item closes as usual"
}
# The placement reading belongs to the run, not to the suite (issue #703). `loop_tree_pids` asks `pgrep` for the
# child's process group and for every level below it, and both calls swallow their stderr: on a host without procps
# the walk names only the child, `outside_write_seen`'s two filters drop that pid, and every difference is recorded
# and none is ever placed with no line saying so. `--strict-outside-write yes` still blocks, but the placement half
# of the rule never fires — and a run started by hand never consults the suite that refuses such a host. So the run
# refuses at its header, before a worktree, a branch or a child exists.
#
# The host is simulated with a PATH of symlinks: every executable the current PATH reaches is linked into one
# directory except `pgrep`, so what is missing is exactly the one tool the suite requires and the run now does too.
case_run_aHostWithoutThePlacementReadingIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p farm dir entry name out status
  local -a dirs
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  farm="$d/path"; mkdir -p "$farm"
  IFS=: read -r -a dirs <<< "$PATH"
  for dir in "${dirs[@]}"; do
    [ -d "$dir" ] || continue
    for entry in "$dir"/*; do
      name=${entry##*/}
      [ "$name" = pgrep ] && continue
      [ -x "$entry" ] || continue
      if [ -e "$farm/$name" ] || [ -L "$farm/$name" ]; then continue; fi
      ln -s "$entry" "$farm/$name" 2>/dev/null || true
    done
  done
  if PATH="$farm" command -v pgrep >/dev/null 2>&1; then
    fail "this case could not take pgrep off the host it simulates"
  fi
  out=$( ( PATH="$farm" run_loop "$p" --items 0 --minutes 90 ) 2>&1 ); status=$?
  assert_eq "2" "$status" "a host without the placement reading is a usage refusal: $out"
  assert_contains "$out" "pgrep" "the refusal names the command the reading is missing"
  assert_contains "$out" "and place none" "and the outcome it would cause, not a bare tool name"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a worktree was prepared on a host that cannot place a write"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
}
# The project's own tree is not the child's: the run's own landings fast-forward the base there
# (`worktree.sh merge-item`), a peer session writes it, and the two readings the run compares are taken up to a
# child's whole wall-clock apart. Measured 2026-10-23 (#274, #276, #285): 5 of 139 items were blocked by that
# comparison and the three cases of that day had written nothing there — every write target in the three
# transcripts lay under `.pi/worktrees/loop/` or the item's evidence directory. So the difference is recorded and
# the item keeps the outcome its work earned; `--strict-outside-write yes` restores the verdict for a tree that is
# exclusive, and the two strict cases pin it.
case_run_aWriterTheRunCanPlaceBlocksTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note item
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A child that writes the project's own tree and leaves a process of its own standing there: the file is taken
  # back before the child ends, so the reading at its exit sees nothing. Only the reading taken *while* it ran can
  # tie the write to the child — that is the evidence this change adds, and it decides the item (#286).
  #
  # On the engine this case was repaired against (HEAD before the reading got a cadence of its own), the run read
  # the project's tree only on its reporting cadence — `LOOP_PROGRESS_SECONDS`, which this case does not lower — so
  # a reading could land outside the writer's life, nothing was placed, and the item was recorded `done`.
  #
  # The write outlives the run's reading by a wide margin, and the process standing beside it outlives the write
  # (issue #673): the reading is taken once per whole second of the child's life, and the difference has to be there
  # when it is taken. Measured on HEAD 2026-10-26, the reading that saw the difference landed 0.45–0.76 s after the
  # write; the writer below stands for 10 s and the file for 8 s, so the margin is ~7 s against a 1 s cadence instead
  # of the ~1 s that a 2 s writer left — the width is what a busy host cannot eat, and the tracker entry's own
  # rate for this case is 1 run in 3 recorded `done` (issue #673). The process is ended with the child's group by
  # the run's own cap, and the case's group is ended by the driver, so nothing is left standing either way.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"
       ( cd "$LOOP_CHILD_ROOT" && exec sleep 10 ) &
       sleep 8; rm -f "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write the run can place in the child's own tree decides the item"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "outside the worktree" "the reason names the tree that changed"
  assert_contains "$note" "attributed to this child" "and says the run tied the difference to this child"
  # …and the reading decides the item **where it is taken**, not at the outcome block after a gate (issue #800): the
  # item's steps carry the reading under the name a later reader looks it up by, and no gate child was started for
  # work the run cannot vouch for — the price the tracker entry names was a whole item *and* its gate.
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write")] | length' "$(state_file "$p")")" \
    "the reading that ended the item is recorded as a step of its own"
  assert_contains "$(jq -r '[.steps[] | select(.name == "outside-write") | .note] | join(" | ")' "$(state_file "$p")")" \
    "attributed to this child" \
    "and the step names the child the process was tied to, which is what the requirement asks the note for"
  assert_contains "$(jq -r '[.steps[] | select(.name == "outside-write") | .note] | join(" | ")' "$(state_file "$p")")" \
    "before any gate child" "and the step says the item ended at that reading"
  assert_eq "0" "$(jq -r '[.steps[] | select(.name == "worker-gate" or .name == "pre-gate-review")] | length' "$(state_file "$p")")" \
    "no pre-gate round and no gate child is started for an item a placed write already ended"
  [ ! -e "$item/worker-gate-report.md" ] || fail "a gate child ran for an item a placed write already ended"
}
# A child has one place beside its change to write (issue #800): the run starts every child in the project's own
# tree, so a write with a project-relative path lands in the tree the landing step needs clean — and "write beside
# the change" was the only path it had. The directory is created before the child starts and named in its prompt;
# what a child writes there is inside the item's own directory, so it is no difference in the project's tree and the
# item keeps the outcome its work earned.
case_run_aChildIsGivenOneScratchDirectory() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/pi-child-events.sh tools/tooling.json
  local d p item scratch prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The child reads its own prompt the way a real child does — the scratch path is in there and nowhere else — so a
  # prompt that names no directory, or names one the run did not create, fails here rather than in a reader's eye.
  cat > "$d/scratch-write.sh" <<'EOF'
case "$1" in worker*) ;; *) exit 0 ;; esac
prompt=$(find "$LOOP_CHILD_ROOT/.pi/issue-loop/items" -name worker-prompt.md | head -1)
scratch=$(sed -n 's/.*scratch directory[^`]*`\([^`]*\)`.*/\1/p' "$prompt" | head -1)
if [ -z "$scratch" ]; then printf 'the prompt names no scratch directory: %s\n' "$prompt" >&2; exit 9; fi
if [ ! -d "$scratch" ]; then printf 'the scratch directory %s does not exist\n' "$scratch" >&2; exit 9; fi
printf 'notes\n' > "$scratch/notes.txt"
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in worker*) bash '$d/scratch-write.sh' \"\$1\" ;; esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  item=$(find "$p/.pi/issue-loop/items" -mindepth 1 -maxdepth 1 -type d | head -1)
  prompt="$item/worker-prompt.md"
  scratch=$(sed -n 's/.*scratch directory[^`]*`\([^`]*\)`.*/\1/p' "$prompt" | head -1)
  [ -n "$scratch" ] || fail "the worker's prompt names no scratch directory"
  assert_contains "$scratch" "$item" "the scratch directory lies inside the item's own directory"
  assert_eq "notes" "$(cat "$scratch/notes.txt" 2>/dev/null || true)" \
    "the directory existed while the child ran, and what it wrote there is still there"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write into the child's own scratch is no difference in the project's tree"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
}
case_run_aPeerWriteWhileAChildStandsDoesNotDecideTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The run starts the child **in the project** (`run_child`), so the child itself and every shell it was started
  # through stand in the project's own tree for the whole item. A difference a peer made while such a child is alive
  # must not decide it, or every difference in that tree would: measured 2026-10-24 (issue #288), an attribution
  # that marked the child's own standing chain turned a peer's write into `blocked` for an item whose work was never
  # touched. The child here does nothing to the tree; this case is the peer.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' 'case "$1" in worker*) sleep 14 ;; esac'
  # The peer keeps the difference in the project's tree until the run has recorded it, and then restores it. The
  # write has to land after the state the run compares against was read (`run_child`'s `before=$(project_state)`,
  # which happens just before the transcript file is created), and it has to still be there at a heartbeat tick;
  # writing once and waiting lands outside that window in about 1 of 40 runs (measured 2026-10-24: the item came
  # back `blocked`, because the peer's own restoration never happened). Writing until the run has recorded it is
  # independent of both, and it is what a peer rewriting a tree looks like from the run's side.
  ( item=""
    for _ in $(seq 300); do
      item=$(ls -d "$p"/.pi/issue-loop/items/* 2>/dev/null | head -1)
      [ -n "$item" ] && break
      sleep 0.2
    done
    [ -n "$item" ] || exit 0
    for _ in $(seq 300); do [ -e "$item/worker-report.md" ] && break; sleep 0.1; done
    for _ in $(seq 60); do
      printf "peer\n" >> "$p/demo-owned.txt"
      [ -e "$item/worker-report.md.outside-write" ] && break
      sleep 0.2
    done
    sleep 0.5; rm -f "$p/demo-owned.txt" ) &
  ( export LOOP_PROGRESS_SECONDS=1
    run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 ) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the child's own standing shell did not make must not decide the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "demo-owned.txt" "the difference is recorded, with the path that changed"
}
case_run_theWorkersOwnShellWriteIsRecordedAndNotPlaced() {
  # files: tools/loop/lib.sh tools/loop/tests/fixtures/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note transcript alive shell_pid
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The narrow rule marks a process only when an ancestor of it worked in the worktree (`pid_left_the_worktree`), so
  # a shell the child forks in the project and never `cd`s out of is found by the walk and placed by nothing — and
  # `run_child` starts every child in the project (`tools/loop/run.sh:1140`), which makes that shell the worker's
  # own. The difference is recorded and the item keeps the outcome its work earned (#704); what this case guards is
  # that it stays so, because the sentence in `guidelines/Backlog.md` §7 that names the shape is not a test of it.
  #
  # The shape is staged by the fixture's `PI_STUB_PROJECT_SHELL` and not by the action: the action is run after a
  # `cd "$LOOP_WORKTREE"` (`tools/loop/tests/fixtures/pi`), a cwd no real child has, so a writer forked from it carries a
  # worktree ancestor and the mark places it. The shell below is forked while the stub still stands in the project,
  # as the child a person starts does, and it stands long enough for the heartbeat's one-second reading to find the
  # difference, then takes it back before the item lands.
  #
  # The shell records its own pid, because the *found* half of the reading is what the case has to pin and
  # `attributed=none` alone cannot: a run whose walk of the child's tree returned nothing prints the same
  # `attributed=none`. The `LOOP-OUTSIDE-WRITE-ALIVE:` field is the reading's other half — the processes that stood
  # in the project at the moment the difference was read — so naming this shell there is what separates "found and
  # placed by nothing" from "never found at all" (issue #704's review, round 1).
  #
  # It stages for the **gate child** only (issue #744): the worker phase is two children now, and both would stage a
  # shell and overwrite the recorded pid, so the pid the case reads would be the tail child's — a process no reading
  # ever saw. The shape under test is one child's own shell, and that child is the one that ran the gate.
  cat > "$d/project-shell.sh" <<'EOF'
case "$1" in worker-tail*) exit 0 ;; esac
printf '%s' "$$" > "${0%/*}/project-shell.pid"
printf 'own\n' >> "$LOOP_CHILD_ROOT/demo-owned.txt"
sleep 8
rm -f "$LOOP_CHILD_ROOT/demo-owned.txt"
EOF
  export PI_STUB_PROJECT_SHELL="$d/project-shell.sh"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review off >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_PROJECT_SHELL
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the mark cannot place is recorded and does not decide the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "demo-owned.txt" "the difference is recorded, with the path that changed"
  transcript=$(find "$p/.pi/issue-loop/items" -name 'worker-report.md.outside-write' | head -1)
  alive=$(grep -m1 '^LOOP-OUTSIDE-WRITE-ALIVE:' "$transcript" || true)
  shell_pid=$(cat "$d/project-shell.pid" 2>/dev/null || true)
  [ -n "$shell_pid" ] || fail "the staged shell recorded no pid, so the found half cannot be read"
  assert_contains "$alive" " $shell_pid " \
    "the reading names the shell that wrote among the processes standing in the project — the shape was found"
  assert_contains "$(cat "$transcript")" "attributed=none" \
    "and places no process of the child's own tree, so the difference does not decide the item"
  # …and the reading states what it cost, which is the half this case could not see (issue #950): the writer above
  # stands for eight seconds, and a reading that answers in twenty-two — 1 010 processes, 6 194 ms for the child's
  # tree and 16 125 ms for the sweep, measured at a pool of forty instances — prints `(none)` about a moment that
  # has passed, honestly and uselessly. One figure per half, with the count the walk paid for, so the transcript
  # says how far from the difference its own answer arrived.
  assert_line_count "$(cat "$transcript")" \
    '^LOOP-OUTSIDE-WRITE-COST: procs=[0-9]+ attributed_ms=[0-9]+ standers_ms=[0-9]+$' 1 \
    "the reading states the processes it walked and what each of its two halves cost"
}
# A child that writes the caller's own tree instead of its branch (issue #983). Item #894 of the run of
# 2026-11-20T09:58:14Z wrote six modified paths and one untracked file into `/home/tim/projects/NaviVeylin` by
# absolute path, left its own tree at the run's base, and answered `LOOP-DIFF-READY`; the run recorded it `blocked`
# with `stop uncommitted` on "reported success but the tree is still at the base commit — nothing was committed",
# which reads as an item nobody worked. The record the run already holds says otherwise — its own outside-write
# reading names every path — so the reason has to carry it, or the work stands uncommitted in the caller's tree with
# nothing naming it as an item's. The write is staged from the action, which the stub runs after its own
# `cd "$LOOP_WORKTREE"`, so no ancestor of the writer worked in the worktree: the difference is recorded
# (`attributed=none`, #704), decides nothing, and the empty tree is what the outcome block reads. The other half — a
# record that carries no reading keeps today's sentence — is pinned beside `run#childClaimWithoutCommitIsBlocked`.
case_run_anEmptyTreeWithAnOutsideWriteNamesThePaths() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  printf '#!/usr/bin/env bash\nprintf "stray\\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"\n' > "$d/worker-action.sh"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a claim with nothing committed is blocked"
  assert_eq "uncommitted" "$(jq -r '.items[0].stopReason // ""' "$(state_file "$p")")" \
    "and the block keeps the class of the arm that stopped it"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  # The sentence stays: the tree is empty and every arm that reads it says so. What follows it is the reading the run
  # took, because a reader told only "nothing was committed" has no way to find the work at all.
  assert_contains "$note" "the tree is still at the base commit — nothing was committed" \
    "the block is still the one the empty tree earns"
  assert_contains "$note" "if that difference is this item's work it is in the caller's tree" \
    "…and an item whose child wrote the project's own tree says where the work went"
  assert_contains "$note" "demo-owned.txt" "with the path the run's own reading recorded"
}
