# run-7 — the `run#` group's bodies 156.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# The pre-screen's decision exclusions reach the tracker through one path (`escalate_prescreen_decisions`), and
# an item that already carries the escalation label is not a new decision: escalating it again posts a second
# identical comment, which is what #110 collected three of (#183).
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
# A branch the run committed for an item and merged is done with: the work is in the base, and the branch
# itself is the run's own leftover. Measured 2026-10-22: 43 of the 53 local branches were already merged
# into the base, and nothing removed them — the run creates a branch per item and never took one away.
case_run_aMergedBranchIsRemoved() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p w branch head out report_branches
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  out=$(run_one_item "$p" "$d" 2>&1) || fail "the run failed"
  branch=$(git -C "$p" branch --list 'fix/issue-*' --format='%(refname:short)')
  [ -z "$branch" ] || fail "the run left the branch of the item it closed behind: $branch"
  # The run deletes this branch by two paths — the item's own release after its merge (`worktree.sh
  # release-branch`, called from run.sh) and the end-of-run sweep of what landed (`prune-landed --apply`, issue
  # #239) — so the assertion above is downstream of both, and disabling one of them alone leaves it true while
  # the other answers for it (issue #698, mutation 42.2). The run's report is printed *between* the two: it reads
  # git before the sweep runs, so it answers what the merge left behind, and nothing the sweep does can make this
  # second assertion true.
  report_branches=$(printf '%s\n' "$out" | sed -n 's/^branches: //p' | tail -1)
  [ -n "$report_branches" ] || fail "the run printed no report line to read — the line this case reads was reworded"
  assert_not_contains "$report_branches" "fix/issue-" \
    "the branch was removed where the run merged it, not by the end sweep that runs after the report"
  # The work is in the base — the branch is gone, the fix is not.
  git -C "$p" ls-tree -r --name-only main | grep -q 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' ||
    fail "the item's change is not in the base"
  # The worktree was released from the branch, not broken by it: it is on no branch of its own, and the next
  # item still cuts its own branch from the base.
  head=$(git -C "$w" rev-parse --abbrev-ref HEAD 2>/dev/null)
  assert_eq "HEAD" "$head" "the worktree is not on the branch that was removed"
}
# The run's own end is where the branches it made go: an item's branch is released after its merge, and every
# other branch the loop names is a leftover once its patches are in the base. The run asked nobody to run
# `loop-clean` afterwards, so a `loop-*` branch that landed when the next run switched off it, and every branch a
# manual landing left behind, stayed for ever (issue #239). The sweep is the run's, and it keeps what still
# carries work, what a worktree holds, and the branch whose change a reviewer refused.
case_run_theEndSweepsTheLandedBranchesItMade() {
  # files: tools/loop/worktree.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  # A branch whose patch is in the base: it was merged, so it carries nothing.
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the landed branch"
  printf 'the fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit the landed branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge the landed branch"
  # A branch that still carries work the base does not have.
  git -C "$p" switch -c fix/issue-2-work >/dev/null 2>&1 || fail "could not create the work branch"
  printf 'the work\n' > "$p/work.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the work (#2)" >/dev/null 2>&1 || fail "could not commit the work branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  # A branch whose change a reviewer refused, landed by hand: the verdict is its owner's, so the branch stays.
  git -C "$p" switch -c fix/issue-3-refused >/dev/null 2>&1 || fail "could not create the refused branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence"
  printf 'the reviewer refused this change\n' > "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence/review-failed-round-1.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the refused one (#3)" >/dev/null 2>&1 || fail "could not commit the refused branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" merge --ff-only fix/issue-3-refused >/dev/null 2>&1 || fail "could not merge the refused branch"
  # A landed branch a worktree holds: the tree is in use, so git would refuse the delete and the branch is its
  # HEAD. The sweep keeps it and names why — the refusal the summary counts as checked out.
  git -C "$p" switch -c fix/issue-4-held >/dev/null 2>&1 || fail "could not create the held branch"
  printf 'the held fix\n' > "$p/held.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the held one (#4)" >/dev/null 2>&1 || fail "could not commit the held branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" merge --ff-only fix/issue-4-held >/dev/null 2>&1 || fail "could not merge the held branch"
  git -C "$p" worktree add "$(scratch)/held" fix/issue-4-held >/dev/null 2>&1 ||
    fail "could not add the worktree that holds the landed branch"
  # The read-only run is what `--apply` means: it names and deletes nothing, the held branch included.
  out=$(run_worktree "$p" prune-landed 2>&1) || fail "the read-only sweep failed: $out"
  assert_contains "$out" "would remove fix/issue-1-landed" "the read-only sweep names the landed branch"
  assert_contains "$out" "kept fix/issue-4-held — checked out" "the read-only sweep keeps the tree's branch"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null ||
    fail "the read-only sweep removed a branch"

  out=$(run_one_item "$p" "$(scratch)" 2>&1) || fail "the run failed: $out"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null 2>&1 &&
    fail "the landed branch survived the run's own end"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-4-held >/dev/null ||
    fail "the landed branch a worktree holds was removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-2-work >/dev/null ||
    fail "the branch that carries work was removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-3-refused >/dev/null ||
    fail "the branch whose change a reviewer refused was removed"
  assert_contains "$out" "removed fix/issue-1-landed" "the landed branch is named as removed"
  assert_contains "$out" "kept fix/issue-2-work" "the branch that carries work is kept"
  assert_contains "$out" "kept fix/issue-3-refused" "the branch whose reviewer refused is kept"
  assert_contains "$out" "kept fix/issue-4-held — checked out" "the branch a worktree holds is kept and named"
  assert_contains "$out" "landed branch(es) removed" "the run's end says what it swept"
  [ -z "$(git -C "$p" branch --list 'loop-*' --format='%(refname:short)')" ] ||
    fail "the run's own branch is a leftover once its work is in the base: $(git -C "$p" branch --list 'loop-*' --format='%(refname:short)') — output: $out"
}
# A head branch the loop published is in no local namespace, so every sweep missed it: `prune-landed` enumerated
# `git branch --list`, and the loop's only push publishes and never deletes (issue #763). The ref sweep gains a
# remote arm beside its local one, and that arm's destructive half owes the one reading a shared remote takes: a
# ref that is the head of an open pull request is somebody's review, and deleting it closes their pull request.
case_run_theRemoteSweepKeepsAnOpenPullRequest() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p origin out refs slug fetched_tip
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the remote"
  # Two published heads whose patches are in the base, neither of them a local branch any more: the residue the
  # loop's own path leaves — it publishes, the work is adopted on the base, and the local copy goes.
  for slug in landed open; do
    git -C "$p" switch -c "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not create the $slug branch"
    printf 'the %s fix\n' "$slug" > "$p/$slug.txt"
    git -C "$p" add -A >/dev/null 2>&1
    git -C "$p" commit -qm "fix: the $slug one (#1)" >/dev/null 2>&1 || fail "could not commit the $slug branch"
    git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
    git -C "$p" merge --ff-only "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not merge the $slug branch"
    git -C "$p" push -q origin main "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not publish the $slug branch"
    git -C "$p" branch -D "fix/issue-1-$slug" >/dev/null 2>&1 || fail "could not drop the local copy of the $slug branch"
  done
  # `fix/issue-1-open` is the head of an open pull request, read through the forge seam the loop already uses.
  mkdir -p "$d/gh" || fail "could not make the forge fixture directory"
  printf '[{"number":7,"headRefName":"fix/issue-1-open","state":"OPEN"}]\n' > "$d/gh/prs.json" ||
    fail "could not write the pull-request fixture"
  sweep_remote_heads() { git -C "$origin" for-each-ref --format='%(refname:short)' 'refs/heads/fix/*' | sort | paste -sd' ' -; }

  # A person's sweep stays a dry run: it names both refs, keeps the pull request's, and deletes nothing.
  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed 2>&1) || fail "the read-only sweep failed: $out"
  assert_contains "$out" "would remove origin/fix/issue-1-landed" "the read-only sweep names the landed head"
  assert_contains "$out" "kept origin/fix/issue-1-open — the head of an open pull request" \
    "the read-only sweep keeps the ref somebody's pull request is"
  assert_eq "fix/issue-1-landed fix/issue-1-open" "$(sweep_remote_heads)" "the read-only sweep deleted a remote ref"

  # A forge that cannot be read is not a forge with no pull requests: an unattended `--apply` deletes nothing.
  out=$(GH_STUB_DIR="$d/gh" GH_STUB_READ_FAIL="pr list" run_worktree "$p" prune-landed --apply 2>&1) ||
    fail "the sweep failed on an unreadable forge: $out"
  assert_contains "$out" "kept origin/fix/issue-1-landed — the open pull requests could not be read" \
    "an unreadable forge keeps every remote ref and names why"
  assert_eq "fix/issue-1-landed fix/issue-1-open" "$(sweep_remote_heads)" "a ref was deleted on a forge nobody could read"

  # `--apply` deletes the landed head and keeps the pull request's.
  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed origin/fix/issue-1-landed" "the landed head is named as removed"
  assert_eq "fix/issue-1-open" "$(sweep_remote_heads)" "the sweep removed the head of somebody's open pull request"

  # A head somebody advanced on the remote after this clone's last fetch. The candidates are resolved on the remote,
  # not in this clone's cache of it, so the tip judged is the published one: the base carries the patches of the tip
  # this clone last fetched and none of the commits added since, so the ref carries work the base does not have and
  # stays. Read from the cache, it would be judged landed at the stale tip and deleted with the commits it gained
  # since — unattended, on a shared remote, against the requirement that only a ref the base carries goes.
  git -C "$p" switch -c fix/issue-1-advanced >/dev/null 2>&1 || fail "could not create the advanced branch"
  printf 'the advanced fix\n' > "$p/advanced.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the advanced one (#1)" >/dev/null 2>&1 || fail "could not commit the advanced branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" merge --ff-only fix/issue-1-advanced >/dev/null 2>&1 || fail "could not merge the advanced branch"
  git -C "$p" push -q origin main "fix/issue-1-advanced" >/dev/null 2>&1 || fail "could not publish the advanced branch"
  fetched_tip=$(git -C "$p" rev-parse "refs/remotes/origin/fix/issue-1-advanced") ||
    fail "could not read the fetched tip of the advanced branch"
  # Somebody's later commit, published on the same head, after that fetch.
  git -C "$p" switch fix/issue-1-advanced >/dev/null 2>&1 || fail "could not check out the advanced branch"
  printf 'a newer tip\n' > "$p/newer.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: a newer tip (#1)" >/dev/null 2>&1 || fail "could not commit the newer tip"
  git -C "$p" push -q origin "fix/issue-1-advanced" >/dev/null 2>&1 || fail "could not advance the published head"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" branch -D fix/issue-1-advanced >/dev/null 2>&1 || fail "could not drop the local copy of the advanced branch"
  git -C "$p" update-ref "refs/remotes/origin/fix/issue-1-advanced" "$fetched_tip" ||
    fail "could not put the cache back to the tip last fetched"

  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed 2>&1) || fail "the sweep failed on an advanced head: $out"
  assert_contains "$out" "kept origin/fix/issue-1-advanced — carries work the base does not have" \
    "the sweep judged a remotely advanced head at the tip this clone last fetched"
  assert_contains "$out" "kept origin/fix/issue-1-open — the head of an open pull request" \
    "the sweep lost the pull request's head beside an advanced one"
  assert_eq "fix/issue-1-advanced fix/issue-1-open" "$(sweep_remote_heads)" \
    "the read-only sweep deleted a remote ref beside an advanced head"

  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed --apply 2>&1) ||
    fail "the apply sweep failed on an advanced head: $out"
  assert_contains "$out" "kept origin/fix/issue-1-advanced — carries work the base does not have" \
    "the sweep removed a head the remote had advanced"
  assert_eq "fix/issue-1-advanced fix/issue-1-open" "$(sweep_remote_heads)" \
    "the sweep deleted a head the remote had advanced"
}
# The base the sweep compared against was the pin the run started on — a frozen `run.base` from the run state — so
# a branch landed during or after the run read as work the base does not have, and the sweep that exists to remove
# it kept it (issue #763). The base is the fetched `origin/<base branch>`.
case_run_theSweepComparesAgainstTheFetchedBase() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p out
  d=$(scratch); p=$(new_project)
  git init -q --bare "$d/origin.git" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$d/origin.git" >/dev/null 2>&1 || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the base"
  # The run records the pin it started on.
  init_state "$p" 1 90
  # A branch that lands on the base after that pin.
  git -C "$p" switch -c fix/issue-2-later >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the later fix\n' > "$p/later.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: landed after the run began (#2)" >/dev/null 2>&1 || fail "could not commit the branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" merge --ff-only fix/issue-2-later >/dev/null 2>&1 || fail "could not merge the branch"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the advanced base"
  mkdir -p "$d/gh" || fail "could not make the forge fixture directory"
  printf '[]\n' > "$d/gh/prs.json" || fail "could not write the pull-request fixture"

  out=$(GH_STUB_DIR="$d/gh" run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed fix/issue-2-later" "a branch the run's own pin predates is swept"
  assert_not_contains "$out" "carries work the base does not have" \
    "the sweep does not compare against the pin the run started on"
}
# A worker handed a change verifies it and applies it; it creates no second change directory for the item.
case_run_aTierBItemWritesNoSecondChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p w prompt package
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  prompt="$p/.pi/issue-loop/items/31/worker-prompt.md"
  package="$p/.pi/issue-loop/items/31/work-package.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  assert_contains "$(cat "$prompt")" "ITEM_CHANGE" "the worker is told where it finds the change it was handed"
  assert_contains "$(cat "$prompt")" "do not write a second" "and forbidden to plan a second one"
  assert_contains "$(cat "$package")" "change: add-prepared-change" "the package names the change"
  assert_eq "add-prepared-change archive" \
    "$(find "$w/openspec/changes" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | tr '\n' ' ' | sed 's/ $//')" \
    "the prepared change is the only change the item wrote (the archive is the worker's own)"
  assert_eq "openspec/changes/add-prepared-change" \
    "$(run_state "$p" get '.changeCopies["31"].source')" "the run recorded the copy it made"
}
# A fork the change's declaration does not settle is a decision naming that fork and the change's line — never a
# re-derived option list, which is how a recorded `2` comes to mean a different option.
case_run_aForkTheChangeDoesNotAnswerIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt report
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  report='LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-decision
LOOP-CHANGE: add-prepared-change
LOOP-ROOT-CAUSE: the prepared change is the plan and it leaves one fork open
LOOP-RED-TEST: none — nothing was changed
LOOP-GATE: not run — the tree is unchanged
LOOP-DECISION: the bound the change leaves open at design.md:5 — options in order: (1) ship it as the change words it, (2) leave the row out'
  stub_per_item_worker "$d" "$report" 'VERDICT: PASS' ':'
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  prompt="$p/.pi/issue-loop/items/31/worker-prompt.md"
  assert_contains "$(cat "$prompt")" "naming the fork and the change's line" "the prompt names where the question goes"
  [ -f "$d/gh.log" ] || fail "nothing was written on the tracker"
  assert_contains "$(cat "$d/gh.log")" "needs-decision" "the item is escalated as a decision"
  assert_contains "$(cat "$d/gh.log")" "design.md:5" "and the question names the change's line"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 31) | select(.verdict == "needs-decision")] | length' "$(state_file "$p")")" \
    "the run recorded the decision verdict"
}
# A change whose premise moved is a diagnosis naming the path that moved, and never a replacement plan.
case_run_aChangeWhosePremiseMovedIsNotRePlanned() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p prompt report
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  report='LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-CHANGE: add-prepared-change
LOOP-ROOT-CAUSE: the change cites a start-item whose shape moved
LOOP-RED-TEST: none — nothing was changed
LOOP-GATE: not run — the tree is unchanged
LOOP-DECISION: the change cites tools/loop/worktree.sh:216, which no longer shows the start-item it claimed — options in order: (1) re-shape the change, (2) retire the item'
  stub_per_item_worker "$d" "$report" 'VERDICT: PASS' ':'
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  prompt="$p/.pi/issue-loop/items/31/worker-prompt.md"
  assert_contains "$(cat "$prompt")" "needs-diagnosis" "the prompt says what a moved claim becomes"
  assert_contains "$(cat "$prompt")" "naming the path that moved" "and that it names the path"
  assert_contains "$(cat "$d/gh.log")" "tools/loop/worktree.sh:216" "the escalation names the path that moved"
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 31) | select(.verdict == "needs-diagnosis")] | length' "$(state_file "$p")")" \
    "the run recorded the diagnosis verdict"
}
# A run ended by a signal ends the child it started (issue #213). The child is put in a process group of its own
# so the wall-clock cap can end it *and its descendants* (#203), which means the run's own traps — the path a
# person's `kill` takes mid-item — used to end the run and leave the child working. The stub child blocks on a
# fifo, which is a child in the middle of its phase, and both the run and the child must be gone afterwards.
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
# HUP is the signal a terminal or a harness sends when it goes away, and it was the signal the run did not trap
# (issue #755): the shell died with no trap run at all, so the item kept `agent/in-progress` — the one label no script
# clears, because `state.sh`'s `unlock` releases the lock and nothing else — and the next pre-screen excluded the item
# as one another change already held. A trapped HUP takes the path TERM takes, and the run's own end is recorded on it:
# `run.stop` is the reason a report read after this process is gone prints, and 50 of the 105 runs this repository has
# archived record no stop, 18 of them having worked items (measured 2026-11-07).
case_run_aHupEndedRunRecordsItsStopAndUnpicksItsItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/tests/fixtures/pi tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/prompts/worker-gate.md tools/pi-child-events.sh tools/tooling.json
  local d p block first status f owner child i alive deadline sigign line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The child names the process the run started for it: the stub `pi`, which is this action's parent.
  printf 'printf "%%s\\n" "$PPID" > %s\n' "'$d/child.pid'" >> "$d/worker-action.sh"
  block="$d/wait.fifo"; mkfifo "$block"
  # The run is started inside a subshell that exits with the run's status instead of dying of the same signal, so the
  # case's own shell is left with no job killed by a signal — its notice of one is a locale's word on the suite's
  # output. The signal goes to the run's own pid, which the state it writes names (`run.ownerPid`), so the case also
  # reads the field the pre-screen's stale-mark repair would read.
  #
  # How long the wait after the signal allows is not measured here (issue #949): the staging this case pays is a
  # duration this host already stretched while it carried the pool, and #928's ten-times-that deadline ran out at
  # 102 s with nothing recorded. The ceiling is the pool's width instead, which is `stop_wait_deadline`'s.
  #
  # The signal's disposition is a stage of its own (issue #978), and the one the gate did not pay: its steps are
  # started detached with `nohup` (`tools/loop/prompts/worker-gate.md`), so `SIGHUP` is ignored on entry and the run's
  # own trap cannot be installed in it — the HUP case then waited out its 4800 ticks on a run no signal could end, in
  # the whole `--from-git` leg, while a focused run of the same tree passed. `run_loop_resetting_hup` puts the
  # disposition back before `run.sh` starts, and the assertion below fails at once if it ever stops doing so instead of
  # spending the wait.
  ( export PI_STUB_WAIT="$block"
    run_loop_resetting_hup "$p" --items 1 --minutes 90 --review off ) > "$d/out" 2>&1 &
  first=$!
  # Held read-write before anything can end the child, so the release below never waits for a reader that is already
  # gone (issue #259 — `labels#trapRemovesInProgressOnSignal` explains the hang that shape cured).
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never reached its child"; }
  f=$(state_file "$p"); owner=0
  for i in $(seq 1 100); do
    owner=$(jq -r '.run.ownerPid // 0' "$f" 2>/dev/null || printf 0)
    [ "$owner" != 0 ] && break
    sleep 0.1
  done
  [ "$owner" != 0 ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never recorded the process that wrote its state"; }
  child=""
  for i in $(seq 1 100); do [ -f "$d/child.pid" ] && { child=$(cat "$d/child.pid"); break; }; sleep 0.1; done
  [ -n "$child" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the child never named the process the run started"; }
  # The item has not answered, so the HUP is the only thing that can end the run (issue #860): a case that signals a
  # run which already finished its item measures the gap between two reads and not the HUP path, which is the
  # `expected '129', got '0'` the loop's gate recorded in a 16-case pool. `run.ownerPid` is written after the traps
  # are installed (`tools/loop/run.sh:843-846`, `:853-854`) and the child writes its pid inside its own action, before
  # it blocks on the fifo (`tools/loop/tests/fixtures/pi:106`, `:114-118`), so both facts read here are stages.
  assert_eq "" "$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)" "the item has not answered when the HUP is sent"
  # …and so is the disposition `run_loop_resetting_hup` staged (issue #978): a run whose shell inherited `SIGHUP`
  # ignored cannot trap it and would outlive the signal, which is a fact this case names here rather than at its
  # deadline. Linux's `/proc` is the only reader of a process's signal mask, so a host without it skips the assertion
  # instead of guessing.
  if [ -r "/proc/$owner/status" ]; then
    sigign=""
    while IFS= read -r line; do
      case "$line" in SigIgn:*) sigign="${line#SigIgn:}"; sigign="${sigign//[[:space:]]/}" ;; esac
    done < "/proc/$owner/status"
    case "${sigign: -1}" in
      1|3|5|7|9|b|d|f) fail "the run's shell (pid $owner) ignores SIGHUP, so the trap this case sends its signal to cannot be installed in it (issue #978)" ;;
    esac
  fi
  kill -HUP "$owner"
  # The case's own clock, not the suite's (issue #860), under a ceiling that is the pool's width and no duration this
  # host measured (issues #928, #949): a run that does not take the signal leaves this case waiting on a child nothing
  # releases, and the suite answers that only at `LOOP_CASE_MAX_SECONDS` times the pool's width — up to four hours in
  # the pool the race was measured in. The deadline is `stop_wait_deadline`: 30 s for every case the pool starts
  # beside this one, a thirtieth of the slot the suite gives this case, and independent of how slow this host was
  # while the case staged. The wait itself ends on the state the run writes: what this case asserts is that the run
  # recorded its stop and its item's result, so the wait is spent on those and not on a tick count read as a machine's
  # slowness. A run that outlives the deadline is named with what this case read, then released and ended, so nothing
  # of it holds the case's stream when the case answers.
  deadline=$(stop_wait_deadline)
  if ! wait_for_run_stop "$f" "$first" "$deadline"; then
    status="${WAIT_PID_STATUS:-124}"
    printf 'go\n' >&8 2>/dev/null || true
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 50 || kill -9 "$first" 2>/dev/null
    exec 8>&-
    fail "a run that took HUP did not end inside $deadline ticks (30 s for each of the ${LOOP_SELFTEST_WORKERS:-1} case(s) the pool starts beside this one; status $status) — its stop was '${WAIT_STOP_SEEN:-}' and its item '${WAIT_ITEM_SEEN:-}'"
  fi
  status=$WAIT_PID_STATUS
  assert_eq "129" "$status" "a run ended by HUP reports the signal it took"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$f")" "SIGHUP" \
    "the run records the signal that ended it as its own stop"
  assert_eq "1" "$(grep -c 'remove-label agent/in-progress' "$GH_STUB_RECORD" || true)" \
    "the interrupted item's in-progress label is removed exactly once"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the interrupted item is recorded blocked"
  # The child is checked while it is still blocked on the fifo, the way `run#interruptedRunEndsTheChildItStarted` does:
  # a trap that leaked the child would pass every assertion above.
  for i in $(seq 1 50); do kill -0 "$child" 2>/dev/null || break; sleep 0.1; done
  alive=0
  kill -0 "$child" 2>/dev/null && alive=1
  if [ "$alive" -eq 1 ]; then
    printf 'go\n' >&8 2>/dev/null || true
    kill -9 "$child" 2>/dev/null
  fi
  exec 8>&-
  [ "$alive" -eq 0 ] || fail "the run HUP ended but the child it started (pid $child) is still running — the trap must end it"
  [ ! -d "$p/.pi/issue-loop/lock" ] || fail "the lock was left behind by the run HUP ended"
}
# The measured red of issue #860, staged on purpose: the signal the case sends reaches no process, so the run goes on
# and a case that waits on it with no clock of its own waits for the suite's bound (minutes times the pool's width).
# A case that bounds its own wait answers here, naming what it read, and leaves nothing holding its stream.
case_run_aHupTheRunNeverTookIsAnsweredAtTheCasesOwnClock() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p block first status f owner gone ended stop_seen item_seen
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  block="$d/wait.fifo"; mkfifo "$block"
  ( export PI_STUB_WAIT="$block"
    run_loop "$p" --items 1 --minutes 90 --review off ) > "$d/out" 2>&1 &
  first=$!
  exec 8<> "$block"
  wait_for_stub_child "$block.ready" || true
  [ -f "$block.ready" ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never reached its child"; }
  f=$(state_file "$p")
  owner=0
  for i in $(seq 1 100); do
    owner=$(jq -r '.run.ownerPid // 0' "$f" 2>/dev/null || printf 0)
    [ "$owner" != 0 ] && break
    sleep 0.1
  done
  [ "$owner" != 0 ] || { printf 'go\n' >&8 2>/dev/null || true; wait_for_pid_end "$first" 100 || kill -9 "$first" 2>/dev/null; exec 8>&-; fail "the run never recorded the process that wrote its state"; }
  # A pid no signal can reach: the process is started and reaped first, so the HUP below is the signal the run never
  # takes — the outcome the case's own wait has to answer instead of the suite's bound.
  ( exit 0 ) & gone=$!
  wait "$gone" 2>/dev/null
  kill -HUP "$gone" 2>/dev/null || true
  wait_for_pid_end "$first" 30 || true
  status="${WAIT_PID_STATUS:-}"
  # What the run recorded is read *before* anything this case does to it, so the failure below names the state the
  # bound was taken on and not the state the case's own cleanup wrote.
  stop_seen=$(jq -r '.run.stop.reason? // ""' "$f" 2>/dev/null)
  item_seen=$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)
  if [ "$status" != 124 ]; then
    printf 'go\n' >&8 2>/dev/null || true
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 50 || kill -9 "$first" 2>/dev/null
    exec 8>&-
    fail "the case's own wait answered '$status' for a run the HUP never reached (pid $first, stop '$stop_seen', item '$item_seen') — expected the bound's 124 inside its own ticks"
  fi
  assert_eq "124" "$status" "a run the HUP never reached outlives the case's own ticks"
  # Nothing ended the run while the case waited, which is what makes this the run that never took the signal rather
  # than one that took it and ended: the record the HUP case reads is still empty.
  assert_eq "" "$stop_seen" "the run the case waited on took no signal"
  # …and the case ends what it held: the child is released, the run is told to end, and its own wait reaps it — so no
  # process of it is left holding the case's stream when the case answers. The signal is sent here and the end waited
  # for under the same clock the case's own wait uses (issue #949): the `TERM`→`KILL` grace inside `loop_end_pid` is
  # 2 s, and a host carrying a sixteen-case pool spends longer than that ending the child it started and writing the
  # item, so a run killed at that grace records no stop and no result — measured 2026-11-17, 14 of 16 concurrent runs
  # of this case failed on the empty item below. The bounded kill stays as the last resort for a run that ignores the
  # signal altogether.
  printf 'go\n' >&8 2>/dev/null || true
  kill -s TERM "$owner" 2>/dev/null || true
  ended=0
  if wait_for_run_stop "$f" "$first" "$(stop_wait_deadline)"; then
    ended=1
  else
    loop_end_pid "$owner"
    wait_for_pid_end "$first" 100 && ended=1
  fi
  exec 8>&-
  [ "$ended" -eq 1 ] || { kill -9 "$first" 2>/dev/null; fail "the run did not end after its child was released and it was told to"; }
  # …and it ended through its own trap, which is the path that ends the child it started (`run.sh`'s `on_exit`), so the
  # process the case waited on is not the only one that ended.
  assert_eq "blocked" "$(jq -r '.items[0].result? // ""' "$f" 2>/dev/null)" "the run recorded the item its signal interrupted"
}
# The wait a signalled run's case is answered with is decided by the state that run writes, under a ceiling that is
# the pool's width (issues #928, #949). The ceiling it replaces was a fixed 30 s — a statement about the *run*, thirty
# times the 1 s grace its trap gives its child, spent as one about the machine — and #928 replaced it with ten times
# the staging the case itself measured, which a loaded host had already stretched and which then ran out anyway: 1 020
# ticks allowed, the stop and the item still empty (`.pi/issue-loop/base-red.log:1029`). Held still here, in four
# parts: the ceiling, which is 30 s for every case the pool starts beside this one, is no function of any duration
# this host measured, and stays inside the case's own bound; a run that recorded its stop and its item's result and
# ended, answered with the status it took as soon as the state carries them; a run that ended without recording them,
# answered with what it did record so the caller's own assertion names the hole instead of this wait's deadline; and a
# run that wrote both and stood, which is the reading the loaded host gave — reported as "recorded and did not end"
# after the tail grace, which is the one thing no tick count could tell from a trap that never ran.
case_run_theStopWaitIsDecidedByTheStateTheRunWrites() {
  # files: tools/loop/tests/loop-cases.sh
  local d f pid status started elapsed slot
  d=$(scratch); f="$d/run.json"
  # The ceiling: the figure a quiet host needs, one per case the pool starts beside this one, and no argument through
  # which a duration this host measured could reach it (issue #949). The 16-slot figure is what #928's 120 s cap made
  # impossible, and that capped figure is the one that ran out.
  assert_eq "300" "$( unset LOOP_SELFTEST_WORKERS; stop_wait_deadline )" \
    "a case outside a pool keeps the 30 s a quiet host needs"
  assert_eq "300" "$( export LOOP_SELFTEST_WORKERS=0; stop_wait_deadline )" \
    "…and so does a pool reported as zero, which is a suite that cannot answer the question"
  assert_eq "1200" "$( export LOOP_SELFTEST_WORKERS=4; stop_wait_deadline )" \
    "a pool of four allows 30 s per slot, in the ticks the wait sleeps in"
  assert_eq "4800" "$( export LOOP_SELFTEST_WORKERS=16; stop_wait_deadline )" \
    "a pool of sixteen allows sixteen of them — the 120 s cap #928 priced is gone, because it is the figure that ran out"
  # …and the ceiling stays inside the slot the suite gives the case, which is why it may scale and need no cap: the
  # suite bounds one case at `LOOP_CASE_MAX_SECONDS` (default 900) seconds per pool slot.
  slot=$(loop_conf_value LOOP_CASE_MAX_SECONDS)
  case "$slot" in ''|*[!0-9]*|0) slot=900 ;; esac
  [ $(( $(stop_wait_deadline) / 10 )) -lt "$(( slot * ${LOOP_SELFTEST_WORKERS:-1} ))" ] \
    || fail "the wait's ceiling is $(($(stop_wait_deadline) / 10)) s, which is not inside the $((slot * ${LOOP_SELFTEST_WORKERS:-1})) s slot the suite gives a case in a pool of ${LOOP_SELFTEST_WORKERS:-1}"

  # A run that records both facts and ends: the wait answers as soon as it has read them, with the status the run took,
  # so the assertions the caller makes read a state that is complete because the run wrote it and not because the
  # deadline arrived.
  printf '{}\n' > "$f"
  ( printf '{"run":{"stop":{"reason":"interrupted by SIGHUP"}},"items":[{"result":"blocked"}]}\n' > "$f"
    sleep 0.3; exit 129 ) &
  pid=$!; started=$(now_ms)
  if ! wait_for_run_stop "$f" "$pid" 300; then
    fail "a run that recorded its stop and its item's result and ended did not answer the wait (status $WAIT_PID_STATUS)"
  fi
  status=$WAIT_PID_STATUS
  assert_eq "129" "$status" "the wait answers with the status the run ended with"
  assert_contains "$WAIT_STOP_SEEN" "SIGHUP" "and names the stop it read off the state"
  assert_eq "blocked" "$WAIT_ITEM_SEEN" "…and the item's result it read beside it"
  elapsed=$(( $(now_ms) - started ))
  [ "$elapsed" -lt 5000 ] || fail "a run that was already ending held the wait ${elapsed} ms — the state decides it, not the deadline"

  # A run that ended without recording either fact: the wait answers with what it read at once, so the caller's own
  # assertion names the hole and the case does not spend its deadline on a process that is gone.
  printf '{}\n' > "$f"
  ( exit 7 ) &
  pid=$!; started=$(now_ms)
  if ! wait_for_run_stop "$f" "$pid" 1200; then
    fail "a run that ended without recording its stop was waited on to the deadline (status $WAIT_PID_STATUS) — the caller's assertion names that hole, not this wait"
  fi
  assert_eq "7" "$WAIT_PID_STATUS" "the wait answers with the status a run that recorded nothing ended with"
  assert_eq "" "$WAIT_STOP_SEEN" "and names the empty state it read rather than a stop the run did not record"
  elapsed=$(( $(now_ms) - started ))
  [ "$elapsed" -lt 5000 ] || fail "a run that had already ended held the wait ${elapsed} ms of its deadline"

  # The reading the loaded host gave: the run recorded its stop and its item's result and was still standing. The wait
  # must answer 124 — nothing was left for it to wait for but the run's end — with the state it read, which is what
  # tells this apart from a trap that never wrote anything.
  printf '{}\n' > "$f"
  ( printf '{"run":{"stop":{"reason":"interrupted by SIGHUP"}},"items":[{"result":"blocked"}]}\n' > "$f"
    sleep 30; exit 129 ) &
  pid=$!; started=$(now_ms)
  if wait_for_run_stop "$f" "$pid" 20; then
    kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
    fail "a run that recorded its stop and stood was reported as ended"
  fi
  assert_eq "124" "$WAIT_PID_STATUS" "a run still standing after the tail grace is the deadline's"
  assert_contains "$WAIT_STOP_SEEN" "SIGHUP" "and the state the deadline names holds the stop the run did record"
  assert_eq "blocked" "$WAIT_ITEM_SEEN" "…beside the item's result, so 'recorded and did not end' is the reading it gives"
  elapsed=$(( $(now_ms) - started ))
  kill -9 "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  [ "$elapsed" -lt 10000 ] || fail "a run that had recorded everything it asserts held the wait ${elapsed} ms — the tail grace is what it spends, not the deadline"
}
# The child's bound was a clock and nothing else (issue #686): over this project's archive the 35 items at ≥250 turns
# held 878 of 1 982 Mtok — 44 % of everything the archive spent — and every one of them was ended only after 45 min,
# or not at all. The bound is the recorded per-role `LOOP_CHILD_TURNS_MAX_<ROLE>` (here the worker's), counted from the
# turns that child added to the item's own event stream (`items/<n>/events.jsonl`, one `turn_end` per turn) where the
# wall clock is already enforced. This case does not wait
# for the bound: the child appends a fixture stream of three turns and then blocks, and the recorded value is 3, so a
# tree that reads neither the key nor the stream leaves the run waiting until the case's own bound ends it. The item
# is recorded `cut`, not `blocked` (issue #790): the bound is the run's own and ends a phase, not the item.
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
# The checks a child runs by hand are the gate's own work, and nothing bounded them (issue #882): `LOOP_GATE_RUNS_MAX`
# refuses a second full run through `tools/loop/gate.sh`, while the same work started outside it was priced only after
# the child had ended, as `metrics.gateRepeat` (issue #857) — 226 such calls held 1.3 h of the 3.1 h gate bucket of the
# run started 2026-11-13T05:47:11Z. The bound is the recorded `LOOP_CHILD_CHECKS_MAX`, counted while the child runs from
# the lines its stream gains, by the rule the report already classifies with: a call that **runs** one of the programs
# the gate's own checks start, less the gate's own run. The child here appends four `turn_end` lines and then blocks —
# two that name the gate's file and run nothing, two that start programs the gate's map names — with the recorded value
# at 2. A tree that counts nothing waits on that child for ever; a tree that counts every call names more than the two
# checks it counted in the line it writes.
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
# A programme the gate's map names, run **whole**, is the gate's own work and not one of the child's checks (issue
# #937). The run started 2026-11-18T22:18:25Z ended 4 of its 11 items at `LOOP_CHILD_CHECKS_MAX=40` — #964 after 64
# checks, #902 after 53, #900 on check 40 — while the children ran 253 checks themselves, 1.9 h of the run's 9.6 h of
# item wall, and the item gate that followed each of the four passed on the tree the bound had left
# (`items/{964,900,902,894}/cut-gate.log`): the bound cut finished work, and what it priced at a focused case's price
# was the suite the gate runs again right after the child. `child_check_calls` counts the calls that **run** a
# programme the map lists, less the gate's own run; this case pins the other half of that rule — a call narrowed to a
# case is a check, and a call that narrows nothing runs the gate's work.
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
# The half the exclusion must not take with it (issue #937): a call narrowed to one case is the focused iteration
# `guidelines/BuildGate.md` §2a hands a child, it is what the check bound exists to price, and it is still counted.
# A rule that excluded every call to a programme the map lists would read zero here, and the end-at-the-bound arm
# keeps its own case (`run#childPastItsCheckBoundIsCut`).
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
# A rotated stream must keep counting (issue #802): the adapter drops the oldest half of the lines and records how
# many turns went with them, and a turn bound that read only the lines still present would fall back to zero every
# time the writer rotated — the child that had already spent its turns would run on. The stream here holds one
# `turn_end` line and a record that says two were dropped: a bound of three is reached, and on the tree before the
# fix the run waits on a child that has taken one turn for ever.
case_run_aRotatedStreamStillCountsTheTurnsItDropped() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo fixture action pid i status out report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=3/' "$LOOP_CONF" > "$conf" ||
    fail "could not record a small turn bound"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=3' "$conf" || fail "this case could not shorten the worker's turn bound"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  fixture="$d/events.jsonl"
  printf '%s\n' '{"type":"stream_rotation","dropped_lines":12,"dropped_bytes":1200,"dropped_turn_ends":2,"at":"2026-01-01T00:00:00Z"}' > "$fixture"
  printf '%s\n' '{"type":"turn_end","message":{"role":"assistant"}}' >> "$fixture"
  action="$d/turn-child.sh"
  cat > "$action" <<EOF
#!/usr/bin/env bash
ev="\${LOOP_CHILD_EVENTS:-}"
[ -n "\$ev" ] || exit 1
cat "$fixture" >> "\$ev"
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
    fail "the run was still waiting on a child whose stream records 2 dropped turns and holds 1, past a bound of 3"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  assert_eq "0" "$status" "a child the run itself ended is not a failed run"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the turn bound ended"
  assert_contains "$(cat "$report")" "after 3 turn(s)" \
    "the count the bound reached includes the turns the rotated stream no longer holds"
  assert_contains "$(cat "$report")" "turn bound of 3 turns" "and the transcript names the bound it reached"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item whose child crossed the bound is recorded cut, not blocked (issue #790)"
  assert_eq "bound" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the bound that ended it is kept beside the result"
  return 0
}
# The recorded `0` is the switch (issue #686): a project whose children should be bounded by their clock alone — or
# one whose agent writes no event stream at all — records that role's key as `0`, as the memory floor's `0` disables
# the floor and the token warning's `0` records no band. The child here takes three turns and then outlives the
# two-second wall clock this case records, so which bound ended it is readable in the transcript: the clock's, never
# a turn bound that is off.
case_run_theRecordedZeroKeepsTheTurnBoundOff() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fixture action out status report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  sed -e 's/^LOOP_CHILD_TURNS_MAX_WORKER=.*/LOOP_CHILD_TURNS_MAX_WORKER=0/' "$conf" > "$conf.zero" || fail "could not record the turn bound off"
  mv "$conf.zero" "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_WORKER=0' "$conf" || fail "this case could not record the worker's turn bound off in loop.conf"
  export LOOP_CONF="$conf"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS'
  # The same fixture stream the bound-on case appends, written by the child's action so the run can see it while the
  # child still runs: with the bound off it must change nothing about how the child ends.
  fixture="$d/events.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$fixture"
  action="$d/turn-child.sh"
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
  assert_contains "$out" "child-turns-max=worker:0" "the run's header says the worker's turn bound is off"
  report="$p/.pi/issue-loop/items/21/worker-report.md"
  [ -f "$report" ] || fail "the item kept no transcript of the child the wall clock ended"
  assert_contains "$(cat "$report")" "LOOP-TIMEOUT: the child exceeded 2 s" \
    "with the bound off, the recorded wall clock is the one that ends the child"
  assert_not_contains "$(cat "$report")" "turn bound" "and no turn bound is named in its transcript"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "the item is recorded cut: the clock that ended it is the run's bound, not a finding about the item"
  return 0
}
# The turn bound was the **item's**, one pot every child of the item spent from, so it decided which phase was
# discarded and the last phase inherited the remainder (issue #784): measured 2026-11-05, #780 spent 80/34/42/41
# turns on its worker, its round before the gate, its gate and its tail and ended the round-1 reviewer at 53 of the
# same 250, and #767 gave its round-2 worker three. Each child is bounded by its own role's key now, and the item's
# old pot is not read at all — this case records one small enough to end the reviewer before its first turn and
# asserts the reviewer instead reaches its own bound of eight turns while the worker keeps the twenty its role
# records. A tree that still reads the item's pot ends the reviewer at the item's bound and says so.
#
# It is also where the header is read against the keys, all six of them (issue #842): the rework round has a key of its
# own and the header listed five roles, so a run could be ended at a bound its own header never printed. The whole
# `child-turns-max=` string is asserted, which is why this case fails when a role is dropped from that loop as well as
# when a figure moves.
case_run_eachChildIsBoundedByItsOwnRolesTurns() {
  # files: tools/loop/tests/fixtures/pi tools/loop/loop.conf tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf fifo worker_fixture reviewer_fixture extra action pid i status out state reviewer_report worker_report shipped
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  conf="$d/loop.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy loop.conf"
  # The keys are appended rather than edited in place: a tree that does not know them yet must still read the item
  # pot below, which is the only bound it has, and the case then fails on the reviewer's transcript instead of on a
  # `sed` that found no line to rewrite.
  {
    printf 'LOOP_CHILD_TURNS_MAX_WORKER=20\n'
    printf 'LOOP_CHILD_TURNS_MAX_REVIEWER=8\n'
    printf 'LOOP_ITEM_TURNS_MAX=10\n'
  } >> "$conf"
  grep -qx 'LOOP_CHILD_TURNS_MAX_REVIEWER=8' "$conf" || fail "this case could not record the reviewer's turn bound"
  # The worker takes ten turns — the whole of the item pot this case records — and returns; the reviewer takes its
  # eight and then waits, so the run has to end it at its own bound rather than before it can start.
  worker_fixture="$d/worker-events.jsonl"
  for i in $(seq 1 10); do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$worker_fixture"
  reviewer_fixture="$d/reviewer-events.jsonl"
  for i in $(seq 1 8); do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$reviewer_fixture"
  fifo="$d/review.fifo"; mkfifo "$fifo"
  action="$d/turns.sh"
  cat > "$action" <<EOF
case "\${1##*/}" in
  worker-prompt.md)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$worker_fixture" >> "\$ev"
    ;;
  reviewer-prompt-*)
    ev="\${LOOP_CHILD_EVENTS:-}"
    [ -n "\$ev" ] || exit 1
    cat "$reviewer_fixture" >> "\$ev"
    : > "$fifo.ready"
    read -r _ < "$fifo" || true
    ;;
 esac
EOF
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$(cat "$action")"
  set -m
  ( export LOOP_CONF="$conf"
    run_loop "$p" --items 1 --minutes 90 --review on > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  [ -e "$fifo.ready" ] || fail "the reviewer never started; the run said: $(cat "$d/out")"
  exec 8<> "$fifo"
  for i in $(seq 1 600); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM -"$pid" 2>/dev/null || kill -TERM "$pid" 2>/dev/null
    printf 'go\n' >&8 2>/dev/null || true
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the run was still waiting 60 s on a reviewer that had taken 8 turns past a recorded bound of 8"
  fi
  wait "$pid"; status=$?
  exec 8>&-
  out=$(cat "$d/out")
  state=$(state_file "$p")
  assert_eq "0" "$status" "a run whose reviewer the role's turn bound ended is not a failed run"
  assert_contains "$out" "child-turns-max=worker:20" "the header names the worker's own bound"
  assert_contains "$out" ",reviewer:8," "and the reviewer's beside it"
  # Every role the header can name, in the order `agent-roles=` uses, as one string: the rework round's own key is the
  # sixth role and its 150 is one of the two of the six that is not a p95 — the reviewer's 81 is a median since issue
  # #1085 (issue #842) — so a key recorded there and a header printing five roles is the disagreement this assertion
  # exists to catch.
  assert_contains "$out" \
    'child-turns-max=worker:20,worker-gate:100,worker-tail:65,worker-rework:150,reviewer:8,reviewer-pre-gate:110' \
    "and every role's figure in that order, the rework round's 150 among the six the project records (issue #842)"
  # …and the six figures a run reads out of the **shipped** configuration, this case's copy standing at its own 20 and
  # 8 above: "the other five unchanged" was otherwise a reading rather than an assertion (issue #842, the correction
  # round), so the shipped file's own numbers are quoted here in the order the header prints them.
  shipped=$(for key in WORKER WORKER_GATE WORKER_TAIL WORKER_REWORK REVIEWER REVIEWER_PRE_GATE; do
    sed -n "s/^LOOP_CHILD_TURNS_MAX_${key}=//p" "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | head -1
  done | paste -sd, -)
  assert_eq "200,100,65,150,81,110" "$shipped" \
    "the six turn bounds the shipped loop.conf records: worker, worker-gate, worker-tail, worker-rework, reviewer, reviewer-pre-gate"
  worker_report="$p/.pi/issue-loop/items/21/worker-report.md"
  reviewer_report="$p/.pi/issue-loop/items/21/reviewer-report-1.md"
  [ -f "$worker_report" ] || fail "the worker kept no transcript"
  [ -f "$reviewer_report" ] || fail "the round the turn bound ended kept no transcript"
  assert_not_contains "$(cat "$worker_report")" "LOOP-TIMEOUT" \
    "the ten turns the worker spent are its own bound's business, not the item's"
  assert_contains "$(cat "$reviewer_report")" \
    "the child reached the recorded turn bound of 8 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role)" \
    "and the reviewer is ended by its own bound, not by the pot the worker had already spent"
  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the item is recorded cut"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its round is recorded as cut, not as a refusal no reviewer made"
  # …and the round the bound ended is restarted once in this run (issue #918), so the stub ends every reviewer
  # prompt at the same bound: a second bound is what makes the item's cut, and the restart is the round's own fact.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-report-1-restart.md" ] ||
    fail "the round the bound ended was not restarted in this run"
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" "round 1 · LOOP_CHILD_TURNS_MAX_REVIEWER=8" \
    "and the record names the round the bound ended, the figure it reached and the file it had written"
  return 0
}
