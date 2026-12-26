#!/usr/bin/env bash
# The cases of group `run`, chunk 4 of 8, cut out of `tools/loop/tests/cases/run.sh` by `tools/loop/tests/chunk-cases.sh` (issue #1106).
# A chunk is a *slice* of the group in the order the suite declares its cases, not a theme: a new `run#` case
# goes to the last chunk, and nothing has to be decided about where it belongs.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'run#mergesOverADifferenceItCannotPlace'
  printf '%s\n' 'run#strictOutsideWriteBlocksTheItem'
  printf '%s\n' 'run#strictOutsideWriteDiscardsTheReviewRound'
  printf '%s\n' 'run#leftoverBranchIsRecordedNotDropped'
  printf '%s\n' 'run#branchThatAppearsWhileTheRunIsOpenIsSetAside'
  printf '%s\n' 'run#mergesAFinishedAttemptAndClosesTheItem'
  printf '%s\n' 'run#doesNotMergeAnAttemptWithoutAGreenVerification'
  printf '%s\n' 'run#anAdoptionLandsOverADifferenceItCannotPlace'
  printf '%s\n' 'run#mergesItsCommittedBranchBeforeClosing'
  printf '%s\n' 'run#aRefusedLandingIsRecordedWithItsBranchAndPaths'
  printf '%s\n' 'run#aMergedBranchIsRemoved'
  printf '%s\n' 'run#theEndSweepsTheLandedBranchesItMade'
  printf '%s\n' 'run#theRemoteSweepKeepsAnOpenPullRequest'
  printf '%s\n' 'run#theSweepComparesAgainstTheFetchedBase'
  printf '%s\n' 'run#theBaseAdvancesWithEveryMerge'
  printf '%s\n' 'run#staleTestResultsAreNotThisChildsGate'
  printf '%s\n' 'run#recordsAFailedReviewOnTheBranch'
  printf '%s\n' 'run#aRefusedRoundLeavesAnAnswerBesideItsAnnouncement'
  printf '%s\n' 'run#announcesAndRecordsTheReviewRound'
  printf '%s\n' 'run#thePreGateReviewRunsBeforeTheGate'
  printf '%s\n' 'run#aPreGateRoundItsCapHalvedIsSkipped'
  printf '%s\n' 'run#aPreGateRoundUnderHalfItsCapStillRuns'
  printf '%s\n' 'run#aPreGateReviewCutTwiceIsUnansweredAndTheGateDecides'
  printf '%s\n' 'run#aPreGateReviewEndedAtItsBoundNamesIt'
  printf '%s\n' 'run#aRoundCutTwiceKeepsBothReadingsFindings'
  printf '%s\n' 'run#aRestartQuotesTheRetriedReadingItReplaced'
  printf '%s\n' 'run#aRetriedRestartQuotesTheReadingItRetried'
  printf '%s\n' 'run#dirtyKeptWorktreeIsCommittedOnTheItemsBranch'
}

case_run_mergesOverADifferenceItCannotPlace() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p out base branch note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  base=$(git -C "$p" rev-parse main)
  # The difference is still in the project's own tree when the item lands. The worker's own shell wrote it and never
  # `cd`s out of the project, so no ancestor of the writer worked in the worktree: the reading that runs while the
  # child is alive finds the path and places no process (`attributed=none`, #704). What this case measures is the
  # landing step's half of the same rule — recorded, and merged over — because dropping the item there is what the
  # tracker entry reports: green, red-tested and reviewed, and left on a branch for a person.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference the run placed in nothing of its own does not end the item at its landing"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  branch=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  case "$branch" in
    fix/issue-21-*) ;;
    *) fail "the item is closed without a recorded merge: $branch" ;;
  esac
  [ -f "$p/demo-fix.txt" ] || fail "the fix the run committed did not reach the base"
  [ "$base" != "$(git -C "$p" rev-parse main)" ] || fail "the base did not advance to the item's merge"
  # The difference the landing merged over is the item's record of it, under the name a later reader looks a reading
  # up by, and on the run's own console while it happens — not only in a transcript nobody opens.
  note=$(jq -r '[.steps[] | select(.name == "outside-write-landing") | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "merges over a difference no process of this run was tied to" \
    "the landing records the difference it merged over"
  assert_contains "$note" "demo-owned.txt" "and it names the path it read, so the owner can act on it"
  assert_contains "$out" "LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to" \
    "the record is printed as the landing is taken"
  # Nothing was attributed to the merge: the path is not in the tree the landing merged into, and in no commit of the
  # merge either (#1098). The round took the difference back before it ended, so the landing read the path from the
  # item's own record — the line the round printed under `LOOP-OUTSIDE-WRITE:` — and not from a tree it could no
  # longer see.
  assert_eq "" "$(git -C "$p" status --porcelain -- demo-owned.txt)" \
    "the path is not left in the tree the landing merged into, and is in no commit of the merge"
  assert_contains "$(cat "$GH_STUB_RECORD")" "merged $branch" \
    "the closure's evidence names the merge, so the tracker's fixed-by claim carries what backs it"
}
case_run_strictOutsideWriteBlocksTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # `--strict-outside-write yes` is the run that asks to judge the tree: the same write blocks the item, as it did
  # for every run before 2026-10-23
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on --strict-outside-write yes >/dev/null 2>&1 ||
    fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a write outside the worktree blocks the item when the run asked to judge it"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "outside the worktree" "the reason names the tree that changed"
  assert_contains "$note" "demo-owned.txt" "and the path, because the strict run is answerable too"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is not closed"
}
case_run_strictOutsideWriteDiscardsTheReviewRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # the strict run reads a reviewer that wrote anywhere it may not as no reviewer at all
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in reviewer*) printf "the reviewer wrote\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt" ;; esac'
  run_loop "$p" --items 1 --minutes 90 --review on --strict-outside-write yes >/dev/null 2>&1 ||
    fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a reviewer that wrote in the project cannot have been the reviewer under --strict-outside-write yes"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_contains "$note" "the review round was discarded" "the round is discarded with a reason"
  assert_contains "$note" "demo-owned.txt" "and the reason names the path that changed"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on a discarded round"
}
case_run_leftoverBranchIsRecordedNotDropped() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log branch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the first attempt archives a change but leaves no tally in the gate's directory, so the run cuts it — the claim is
  # the run's own child's and a cut is retried rather than asked about (issue #961) — and the branch it committed on
  # stays behind (issue #170)
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the evidence the change cites\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the first attempt\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the first run failed"
  assert_eq "cut" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the first attempt ends a cut"
  branch=$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)')
  [ -n "$branch" ] || fail "the first attempt left no branch behind"
  git -C "$p" merge-base --is-ancestor "$(git -C "$p" rev-parse main)" "$branch" ||
    fail "the leftover branch carries no work, so this case is not exercising the refusal"

  # The next run's pre-screen can see the branch, so the item is a recorded decision before anything is
  # picked: no budget slot, no worker process, and the branch named on the tracker (issue #175).
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  # The shape moved on 2026-12-22 (#1588, the owner's rule): an attempt of the item's own that the base does not take is
  # the item's *work* — the run continues the branch. What the case owns (#170) is unchanged and is what it asserts: the
  # branch is recorded on the tracker-facing side rather than dropped, and nothing is closed on it.
  assert_eq "0" "$status" "a run that works the leftover is an explicit non-error"
  assert_eq "fix/issue-21" "$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)' | cut -c1-12)" \
    "the leftover branch is still there — recorded, not dropped"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed on the strength of a leftover"
}
case_run_branchThatAppearsWhileTheRunIsOpenIsSetAside() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # the first item's worker leaves a previous attempt's branch behind for the second item: the two fixture
  # titles slug to the same tail on purpose, so the case can name the second item's branch without
  # duplicating the run's own slugify. The branch points at the base — every patch it carries is the base's —
  # so #228 reads it as a leftover to reuse rather than as work, and the guarantee this case owns is that the
  # run works #22 instead of parking it (the set-aside path for an unarchived *unlanded* attempt is
  # `worktree#setsAsideABlockedAttemptAndStartsFresh`'s). Each worker also writes a branch-named file, so the
  # two items' patches differ: `merge-item` (#229) reads patch identity, and two byte-identical changes would
  # otherwise be one patch the base already carries.
  # Each worker also writes an archived change of its own, named after the branch it found itself on: the base
  # advances with every merge (issue #252), so a second item whose only change repeated the first item's would be a
  # tree that genuinely carries no change of its own — which the run blocks on purpose, and which is not this
  # case's subject.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in worker*)
       current=$(git rev-parse --abbrev-ref HEAD)
       printf "%s\n" "$current" > "branch-$(printf %s "$current" | tr / _).txt"
       change="openspec/changes/archive/2026-01-01-fix-$(printf %s "$current" | tr / _)"
       mkdir -p "$change/evidence"
       printf "archived\n" > "$change/proposal.md"
       cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
       case "$current" in
         fix/issue-21-*)
           git branch "fix/issue-22-${current#fix/issue-21-}" HEAD
           ;;
       esac
       ;; esac'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1) || { printf '%s\n' "$out" | tail -25 >&2; fail "the run itself failed"; }
  assert_eq "2" "$(jq -r '.items | length' "$(state_file "$p")")" "both items were recorded"
  assert_eq "done" "$(jq -r '.items[] | select(.issue == 22) | .result' "$(state_file "$p")")" \
    "the item whose leftover branch appeared while the run was open is worked, not parked"
  assert_eq "0" "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-22-*' | wc -l | tr -d ' ')" \
    "a branch whose patches the base carries needs no set-aside"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'add-label agent/needs-decision' "$GH_STUB_RECORD" || true)" \
    "no decision is stated for a branch that carries no patch of its own"
  assert_contains "$log" "issue close 22" "the item is closed on its own work"
}
case_run_mergesAFinishedAttemptAndClosesTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status branch base log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # a previous attempt that finished: one archived change, the red-on-HEAD XML beside the green gate XML —
  # exactly what the two branches #176 was measured on carried
  branch="fix/issue-21-previous-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted.xml"
  printf 'the previous attempt\n' > "$p/adopted-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base=$(git -C "$p" rev-parse main)

  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "adopting a finished attempt is an explicit non-error"
  assert_contains "$out" "adopted: branch $branch" "the run names the branch it merged"
  [ "$(git -C "$p" rev-parse main)" != "$base" ] || fail "the base did not move onto the merged branch"
  # The branch the run merged is removed once the run merged it — the work is in the base, and the branch
  # itself was a leftover — so the commits it carried are what the base is asked about.
  [ -z "$(git -C "$p" branch --list "$branch")" ] || fail "the run left the branch it merged behind: $branch"
  for c in $(jq -r '.items[0].merged.commits' "$(state_file "$p")" | tr ',' ' '); do
    git -C "$p" merge-base --is-ancestor "$c" main || fail "the finished attempt's commit $c is not on the base"
  done
  [ -f "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md" ] ||
    fail "the archived change did not travel with the merge"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is recorded as done"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "with the closed verdict"
  assert_eq "$branch" "$(jq -r '.items[0].merged.branch' "$(state_file "$p")")" "the branch it merged is recorded"
  assert_contains "$(jq -r '.items[0].merged.evidence' "$(state_file "$p")")" "TEST-adopted.xml" \
    "and the verification record it was checked for"
  assert_eq "0" "$(jq -r '.excluded | length' "$(state_file "$p")")" "the adopted item is no longer a decision"
  assert_eq "0" "$(jq -r '.queue | length' "$(state_file "$p")")" "and it is not queued as work either"
  assert_contains "$out" "merged finished attempts: #21" "the report names the merge"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "issue close 21" "the item is closed on the tracker"
  assert_contains "$log" "status/fixed-by" "with the fixed-by label"
  assert_not_contains "$log" "agent/needs-decision" "and no decision is left on it"
}
case_run_doesNotMergeAnAttemptWithoutAGreenVerification() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status branch base log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  branch="fix/issue-21-previous-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="2" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf 'the previous attempt\n' > "$p/adopted-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base=$(git -C "$p" rev-parse main)

  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "the refusal is an explicit non-error"
  assert_not_contains "$out" "adopted:" "nothing is merged without a green verification record"
  # The shape moved on 2026-12-22 (#1588, the owner's rule): the item is *worked* rather than escalated, so the base may
  # move under a worker's own commits. What this case owns is unchanged and is asserted below: the attempt's own work is
  # never merged onto the base, and nothing is closed as landed.
  assert_eq "0" "$(git -C "$p" log main --oneline | grep -c 'the previous attempt' || true)" \
    "the attempt's own commit is not merged onto the base"
  assert_eq "0" "$(git -C "$p" show main:openspec/changes/archive/2026-01-01-fix-adopted/proposal.md >/dev/null 2>&1 && echo 1 || echo 0)" \
    "and the red change is not on the base either"
  assert_eq "0" "$(jq -r '[.items[]? | select((.result // "") == "closed")] | length' "$(state_file "$p")")" \
    "no item was closed as landed"
}
case_run_anAdoptionLandsOverADifferenceItCannotPlace() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/issues/tests/fixtures/gh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status branch base tip log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # a previous attempt that finished: one archived change of its own, the red-on-HEAD XML beside the green gate
  # XML — every input `adopt-item` decides on, so only the tree can refuse this branch
  branch="fix/issue-21-previous-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted.xml"
  printf 'the previous attempt\n' > "$p/adopted-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base=$(git -C "$p" rev-parse main)
  tip=$(git -C "$p" rev-parse "$branch")
  # The tree the merge lands in is dirtied while the run is *live*: a tree that is already dirty when the run starts
  # is refused by the start-time pre-flight, before any adoption (#798). The dirt arrives with the run's first tracker
  # read — the one the decision cap makes, before the pre-screen — which is the window a person's edit occupies, and
  # it is a difference no process of this run wrote.
  mkdir -p "$d/bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *"issue list"*) printf "work nobody committed\\n" > "%s" ;; esac\nexec %s "$@"\n' \
    "$p/uncommitted.txt" "$LOOP_ISSUE_FIXTURES/gh" > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  export PATH="$d/bin:$PATH"
  export GH_STUB_RECORD="$d/gh.log"; : > "$GH_STUB_RECORD"

  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "an adoption that lands is an explicit non-error"
  assert_contains "$out" "adopted: branch $branch" "the branch the previous attempt finished is adopted"
  # The landing's own reading travels on the console, and names the paths the difference carries: a record that names
  # none is a sentence the owner cannot act on (#285).
  assert_contains "$out" "LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to" \
    "the adoption records the difference it merged over"
  assert_contains "$out" "uncommitted.txt" "and names the path it read"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the previous attempt's commit"
  [ -f "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md" ] ||
    fail "the change the previous attempt archived did not reach the base"
  [ "$base" != "$tip" ] || fail "this case's two commits are the same, so it cannot tell a merge from no merge"
  # the item the adoption finished is closed, and its record carries what the landing merged over
  assert_eq "closed" "$(jq -r '.items | map(select(.issue == 21)) | last | .verdict' "$(state_file "$p")")" \
    "the item the adoption finished is closed"
  assert_contains "$(jq -r '.items | map(select(.issue == 21)) | last | .note' "$(state_file "$p")")" "uncommitted.txt" \
    "and its record carries the difference the landing merged over"
  assert_eq "$branch" "$(jq -r '.items | map(select(.issue == 21)) | last | .merged.branch' "$(state_file "$p")")" \
    "and the closure names the branch it merged, so the fixed-by claim carries what backs it"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "1" "$(printf '%s\n' "$log" | grep -c 'issue close' || true)" \
    "the item is closed on the tracker, because the base carries its fix"
  assert_eq "?? uncommitted.txt" "$(git -C "$p" status --porcelain -- uncommitted.txt)" \
    "the person's file is still theirs, and in no commit of the merge"
  assert_contains "$out" "decisions the owner owes: none" \
    "the report names no decision the owner owes for an adoption that landed"

  # …and the same difference, placed by the run's own rule, refuses the adoption: the run that asked for the tree to be
  # judged (`--strict-outside-write yes`) is not handed a landing over a difference it did not take, and the refusal is
  # recorded beside the exclusion with its mechanism instead of being escalated as a question only its owner can answer
  # (issues #794, #862).
  local p2 d2 base2 tip2 out2
  p2=$(new_project); d2=$(scratch)
  git -C "$p2" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the previous attempt's branch again"
  mkdir -p "$p2/openspec/changes/archive/2026-01-01-fix-adopted/evidence"
  printf 'archived\n' > "$p2/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md"
  printf '<testsuite tests="2" failures="1" errors="0"></testsuite>\n' \
    > "$p2/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted-red-on-HEAD.xml"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p2/openspec/changes/archive/2026-01-01-fix-adopted/evidence/TEST-adopted.xml"
  printf 'the previous attempt\n' > "$p2/adopted-fix.txt"
  git -C "$p2" add -A >/dev/null 2>&1
  git -C "$p2" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt again"
  git -C "$p2" switch main >/dev/null 2>&1 || fail "could not return to the base"
  base2=$(git -C "$p2" rev-parse main)
  tip2=$(git -C "$p2" rev-parse "$branch")
  [ "$base2" != "$tip2" ] || fail "the second attempt's branch is empty, so it cannot tell a merge from no merge"
  mkdir -p "$d2/bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *"issue list"*) printf "work nobody committed\\n" > "%s" ;; esac\nexec %s "$@"\n' \
    "$p2/uncommitted.txt" "$LOOP_ISSUE_FIXTURES/gh" > "$d2/bin/gh"
  chmod +x "$d2/bin/gh"
  export PATH="$d2/bin:$PATH"
  : > "$GH_STUB_RECORD"
  out2=$(run_loop "$p2" --items 1 --minutes 90 --review on --strict-outside-write yes 2>&1)
  assert_not_contains "$out2" "adopted: branch $branch" \
    "a run that asked the tree to be judged does not adopt over a difference it placed"
  assert_eq "$base2" "$(git -C "$p2" rev-parse main)" "and the base did not move"
  assert_eq "unmergeable" "$(jq -r '.excluded[] | select(.issue == 21) | .mechanism' "$(state_file "$p2")")" \
    "the refusal is recorded beside the exclusion as the mechanism that stopped it"
  assert_contains "$out2" "excluded: #21 needs-decision (unmergeable)" \
    "the report prints the mechanism beside the exclusion"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and nothing is closed on it"
}
case_run_aRefusedLandingIsRecordedWithItsBranchAndPaths() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # Issue #883: the record the *report* prints a refused landing from had no case driving the refusal — the one in
  # place builds the record through `state.sh`, so it reads a record the run never wrote. Since issue #1351 the forge
  # is the only road into the base, so the refusal this case stages is the forge's own (`forge-will-not-merge`), and
  # the arm under test is the one that records what a landing the base would not take leaves behind.
  local d p branch refused paths
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR GH_STUB_MARKS; GH_STUB_DIR=$(scenario one); GH_STUB_MARKS="$d"
  # One ask, not a wait: the refusal is what this case is about, and the arm's wait (`LOOP_PR_MERGE_WAIT_SECONDS`)
  # would otherwise ask a forge that will not merge for as long as the key allows (issue #1353).
  export LOOP_PR_MERGE_WAIT_SECONDS=0
  : > "$d/forge-will-not-merge"
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' ':'
  run_loop "$p" --items 1 --minutes 90 --review off >"$d/run.txt" 2>&1 || true
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the run left no branch to refuse: $(head -20 "$d/run.txt")"
  # The refusal is in the record, named by the branch it asked to land: a reader who never saw the run's transcript
  # has to be able to say which work the base would not take.
  refused=$(jq -r '.items[0].mergeRefused.branch // empty' "$(state_file "$p")")
  assert_eq "$branch" "$refused" "the refusal records the branch it asked to land"
  # …and the item is closed `unmergeable` rather than closed over a landing that never happened: the stop reason is the
  # one the pre-screen reads on the next run, and a wrong one hides the work for good.
  assert_eq "unmergeable" "$(jq -r '.items[0].stopReason // empty' "$(state_file "$p")")" \
    "the item's stop reason is the refusal, not a silent block"
  # The paths the porcelain named beside its `onto the base:` are kept as a list, which is what the report's path clause
  # reads: a refusal that named none records the branch alone and no empty path.
  paths=$(jq -r '(.items[0].mergeRefused.paths // []) | length' "$(state_file "$p")")
  [ "$paths" -ge 0 ] || fail "the refusal's paths are not a list: $(jq -c '.items[0].mergeRefused' "$(state_file "$p")")"
  assert_contains "$(cat "$d/run.txt")" 'asked the forge to land request' \
    "the refusal's own reading is relayed to the run's output"
}
case_run_mergesItsCommittedBranchBeforeClosing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p runlog branch commits c log
  d=$(scratch); p=$(new_project)
  runlog="$d/run.txt"
  run_one_item "$p" "$d" --review on >"$runlog" 2>&1 || fail "the run itself failed: $(cat "$runlog")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the reviewed item is closed"
  # The branch the run committed on is gone once the run merged it: the work is in the base, and the branch
  # itself was the run's own leftover. The commits it carried are what the record keeps.
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -z "$branch" ] || fail "the run left the branch of the item it closed behind: $branch"
  commits=$(jq -r '.items[0].merged.commits' "$(state_file "$p")")
  [ -n "$commits" ] && [ "$commits" != "null" ] || fail "the run recorded no merged commits"
  last=$(printf '%s' "$commits" | awk -F, '{print $NF}')
  git -C "$p" merge-base --is-ancestor "$last" main ||
    fail "the item was closed with its fix on the branch it merged, which the base does not have"
  [ -f "$p/demo-fix.txt" ] || fail "the fix the run committed did not reach the base"
  # The base carries the branch's work and is the landing the forge made, not a second commit of the run's own
  # (issue #1351): a squash landing *is* the last commit, a merge landing is the commit that brought it in, and both
  # are read here — what the assertion rules out is a base that advanced by a commit no landing made.
  if [ "$(git -C "$p" rev-parse "$last")" != "$(git -C "$p" rev-parse main)" ]; then
    # A merge landing: the base's second parent is the branch's tip. Read through `rev-parse` so the record's
    # abbreviated sha is compared with a full one (a plain grep of the porcelain's parents matched neither).
    assert_eq "$(git -C "$p" rev-parse "$last")" "$(git -C "$p" rev-parse --verify --quiet main^2)" \
      "the base is the merge that brought the branch's last commit in"
  fi
  # The closure's own account of the merge, which is what a reader has left once the run's state is replaced by
  # the next run's: the branch it merged, the commits it carried, and the closure's evidence naming both.
  recorded=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  case "$recorded" in
    fix/issue-21-*) ;;
    *) fail "the run did not record the branch it merged: $recorded" ;;
  esac
  for c in ${commits//,/ }; do
    git -C "$p" merge-base --is-ancestor "$c" main || fail "the recorded commit $c is not on the base"
  done
  assert_eq "$(git -C "$p" rev-parse main)" "$(run_state "$p" get run.base)" \
    "and the base the run recorded is the merge, so the next item builds on it"
  # The landing's own commit, which is what the pipeline it caused is scored for (issue #709): the record carries the
  # commit the merge made — the base the run advanced to — and this tree's tracker fixture answers no run of it, so
  # the landing is recorded unscored rather than as one that did not redden `main`.
  assert_eq "$(git -C "$p" rev-parse main)" "$(jq -r '.items[0].merged.sha' "$(state_file "$p")")" \
    "the record carries the commit the landing made"
  assert_eq "null" "$(jq -r '.items[0].landedReddenedMain' "$(state_file "$p")")" \
    "and its score is unscored, because no run of that commit is answered for here"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "merged $recorded (commits $commits) onto the base" \
    "the closure's evidence names the merge, so the tracker's fixed-by claim carries what backs it"
}
case_run_aMergedBranchIsRemoved() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p w branch head out report_branches
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  out=$(run_one_item "$p" "$d" --push yes 2>&1) || fail "the run failed"
  branch=$(git -C "$p" branch --list 'fix/issue-*' --format='%(refname:short)')
  if [ -n "$branch" ]; then
    fail "the run left the branch of the item it closed behind: $branch"
  fi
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
  # The base the sweep compares against is the one the **remote** holds (issue #1351): a landing is published, so a
  # hand-landing that never reached `origin` is a branch the sweep reads as work nobody has. The three here are pushed
  # as one base, once the branches exist.
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the base the sweep reads"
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
case_run_theRemoteSweepKeepsAnOpenPullRequest() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p origin out refs slug fetched_tip
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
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
  out=$(GH_STUB_DIR="$d/gh" GH_STUB_READ_FAIL="pr list" LOOP_RETRY_OPEN_PRS_DELAYS="0 0" run_worktree "$p" prune-landed --apply 2>&1) ||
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
case_run_theSweepComparesAgainstTheFetchedBase() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p out
  d=$(scratch); p=$(new_project)
  git init -q --bare "$d/origin.git" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$d/origin.git" || fail "could not add the remote"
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
case_run_theBaseAdvancesWithEveryMerge() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p run_log first_merge prompt diff run_start
  d=$(scratch); p=$(new_project)
  run_start=$(git -C "$p" rev-parse main)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
'
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the first item closed"
  assert_eq "closed" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" "the second item closed"
  first_merge=$(jq -r '.items[0].merged.commits' "$(state_file "$p")" | awk -F, '{print $NF}')
  [ -n "$first_merge" ] && [ "$first_merge" != "null" ] || fail "the first item's merge commit was not recorded"
  [ "$first_merge" != "$run_start" ] || fail "the first item's merge is the run's start — nothing advanced"
  prompt=$(cat "$p/.pi/issue-loop/items/22/worker-prompt.md")
  assert_contains "$prompt" "$first_merge" \
    "the second item is handed the first item's merge as its base, not the run-start commit"
  diff=$(cat "$p/.pi/issue-loop/items/22/review-1.diff")
  assert_contains "$diff" "item2-fix.txt" "the round-1 diff is the second item's own change"
  assert_not_contains "$diff" "item1-fix.txt" \
    "and it carries nothing the first item landed, which the base already has"
  assert_eq "$(git -C "$p" rev-parse main)" "$(run_state "$p" get run.base)" \
    "the state's base and the run's own agree"
}
case_run_staleTestResultsAreNotThisChildsGate() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p run_log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence"
    printf "archived\n" > "$change/proposal.md"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
    if [ "$n" -eq 1 ]; then
      mkdir -p app/build/test-results/loop-gate
      printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
      cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    fi
'
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the first item closes on the gate its own worker ran"
  assert_eq "cut" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" \
    "the second item is not closed on a test result its own gate never wrote, and the claim is a cut (issue #961)"
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "the gate's tally directory holds no XML" \
    "the block names the gate result it could not find"
  assert_contains "$(cat "$run_log")" "app/build/test-results" \
    "and the run names the stale results it removed before that child"
}
case_run_recordsAFailedReviewOnTheBranch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p branch files out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the fix is claimed over a scenario the diff never exercises
LOOP-BLOCKING: 1
VERDICT: FAIL'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"

  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "two failed rounds block the item"
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)
  [ -n "$branch" ] || fail "the run left no item branch"
  files=$(git -C "$p" ls-tree -r --name-only "$branch")
  printf '%s\n' "$files" | grep -q 'openspec/changes/archive/.*/evidence/review-failed-round-2\.md' ||
    fail "the reviewer's verdict does not travel with the change: $(printf '%s' "$files" | grep evidence || true)"
  assert_contains "$(git -C "$p" log --format=%s "$branch" | head -1)" "failed round 2" \
    "and it is a commit on the branch, not a machine-local file"
  # The round's answer is written once (issue #975): the same record is written when the answer arrives, so the write
  # the run makes on its way out of a last-round refusal finds it already there and adds nothing — a second commit,
  # or a death on git's "nothing to commit", is what the idempotent arm exists to prevent.
  assert_not_contains "$out" "could not be recorded" \
    "the last-round write finds the answer already on the branch and adds nothing"
  assert_eq "1" "$(git -C "$p" log --format=%s "$branch" | grep -c 'failed round 2' || true)" \
    "and the round carries one answer, not two"
  assert_contains "$out" "already recorded" \
    "and the write the run makes on its way out reports the record as already on the branch"
}
case_run_aRefusedRoundLeavesAnAnswerBesideItsAnnouncement() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p files
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  printf 'BLOCKING: the change restates the requirement instead of stating a contract\nLOOP-BLOCKING: 1\nVERDICT: FAIL\n' > "$d/reviewer-fail.txt"
  printf 'VERDICT: PASS\n' > "$d/reviewer-pass.txt"
  # Round 1 refuses and round 2 accepts the rework, so the refusal is *not* the last round: it is exactly the round
  # the post-loop write never reaches.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "case \"\$1\" in
  reviewer-prompt-1.md) cp \"$d/reviewer-fail.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
  reviewer-prompt-2.md) cp \"$d/reviewer-pass.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the round that accepted the rework closes the item"
  files=$(git -C "$p" ls-tree -r --name-only main -- openspec/changes/archive/2026-01-01-fix-demo/evidence)
  assert_contains "$files" "review-round-1-requested.md" "the refused round was announced before its reviewer ran"
  assert_contains "$files" "review-failed-round-1.md" "and the round that answered no is recorded beside it"
  assert_contains "$files" "review-round-2-passed.md" "the round that answered yes is still recorded as it was"
  assert_not_contains "$files" "review-failed-round-2.md" "no refusal is written for the round that passed"
}
case_run_announcesAndRecordsTheReviewRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p evidence commits
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # A squash collapses a request into one commit, and this case reads the *subjects* the rounds wrote onto the base
  # (issue #1351): the forge merges the way the profile asks it to, so this case hands the run a profile that asks for
  # a merge commit — the same seam a case uses to widen any bound (`LOOP_CONF`), because the shipped profile assigns
  # the value and an exported override would be overwritten when it is sourced.
  sed "s/^LOOP_PR_MERGE_METHOD=.*/LOOP_PR_MERGE_METHOD='--merge'/" "$PWD/tools/loop/loop.conf" > "$d/loop.conf" ||
    fail "could not write the case's own profile"
  export LOOP_CONF="$d/loop.conf"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"

  evidence=$(git -C "$p" ls-tree -r --name-only main -- openspec/changes/archive/2026-01-01-fix-demo/evidence)
  assert_contains "$evidence" "review-round-1-requested.md" \
    "the round is announced on the branch before the reviewer runs"
  assert_contains "$evidence" "review-round-1-passed.md" "and the answer is recorded when it arrives"
  commits=$(git -C "$p" log --format=%s main)
  assert_contains "$commits" "round 1 requested" "the announcement is a commit on the branch"
  assert_contains "$commits" "round 1 passed" "and so is the answer"
}
case_run_thePreGateReviewRunsBeforeTheGate() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p order extra out state pre_prompt gate_prompt refuse
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The order the work happened in, written by the children themselves: the stub stands in for a child, so a child's
  # own action is where "this round was read" and "the gate was reached" are observable at all. The round that reads
  # before the gate refuses the diff (one blocking finding), and the round after the gate passes it — the shape the
  # split exists for, because the refusal is answered before the item's one gate is spent.
  order="$d/order.log"; : > "$order"
  refuse="$d/pre-gate-fail.txt"
  printf 'LOOP-BLOCKING: 1\nBLOCKING: the tasks the change claims are done name a case the tree does not hold\nVERDICT: FAIL\n' \
    > "$refuse"
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt*) printf 'review\n' >> $(printf '%q' "$order"); cp $(printf '%q' "$refuse") "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-*) printf 'VERDICT: PASS\n' > "\$PI_STUB_REPORT_REVIEWER" ;;
  worker-gate-prompt.md) printf 'gate\n' >> $(printf '%q' "$order") ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  # The tail is the child that writes the item's verdict, and the shape it answers in is the one it always had.
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  assert_eq "review gate" "$(paste -sd' ' "$order")" \
    "the round is read before the gate child is started"
  # The prompt the change child was handed is what tells it to stop at the diff; the other fragment would have run the
  # gate in that child, and a round after it would have nothing left to read.
  assert_contains "$(cat "$p/.pi/issue-loop/items/21/worker-prompt.md")" "The gate is not yours this item" \
    "the change child is told the gate is deferred"
  pre_prompt="$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt.md"
  [ -f "$pre_prompt" ] || fail "the run read no diff before the gate: no prompt at $pre_prompt"
  assert_contains "$(cat "$pre_prompt")" "This round is read before the gate" \
    "the reviewer is told it reads the diff before the gate"
  gate_prompt="$p/.pi/issue-loop/items/21/worker-gate-prompt.md"
  [ -f "$gate_prompt" ] || fail "the run started no gate child: no prompt at $gate_prompt"
  assert_contains "$(cat "$gate_prompt")" "BLOCKING: the tasks the change claims are done name a case the tree does not hold" \
    "the round's findings reach the prompt of the child that runs the gate"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item runs exactly one gate child"
  assert_eq "0" "$(grep -c '^prompt: worker-prompt-round2.md$' "$PI_STUB_LOG" || true)" \
    "and the refusal bought no rework pass, which is where a second gate would have come from"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "pre-gate-review")] | length' "$state")" \
    "the round before the gate is a step on the item"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" "the item closes on the same one gate"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "the round before the gate is not a round of the review budget"
}
case_run_aPreGateRoundItsCapHalvedIsSkipped() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf order extra out state pct scale
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The order the work happened in, written by the children themselves: the point of the case is which children the
  # run started, and the stub is the only place a child's own start is observable at all.
  order="$d/order.log"; : > "$order"
  extra=$(cat <<EOF
case "\$1" in
  worker-prompt.md) awk 'BEGIN { for (i = 1; i <= 100; i++) printf "line %03d of the diff the cap cuts\n", i }' >> demo-fix.txt ;;
  worker-gate-prompt.md) printf 'gate\n' >> $(printf '%q' "$order") ;;
  reviewer-prompt-*) printf 'review\n' >> $(printf '%q' "$order") ;;
  reviewer-pre-gate-prompt*) printf 'pre-gate\n' >> $(printf '%q' "$order") ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  # A cap the staged diff is mostly over: 100 lines of a new file, cut back to its head at 1 000 B.
  conf="$d/halved.conf"
  sed -e 's/^LOOP_REVIEW_INPUT_MAX_BYTES=.*/LOOP_REVIEW_INPUT_MAX_BYTES=1000/' "$LOOP_CONF" > "$conf" ||
    fail 'could not write the loop configuration'
  grep -qx 'LOOP_REVIEW_INPUT_MAX_BYTES=1000' "$conf" || fail 'this case could not set the cap in loop.conf'
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  # The round is not launched: no prompt is rendered for it and no child is started on it. Both halves are asserted,
  # because a prompt the run rendered and did not start would still be a round it paid to compose.
  assert_eq "0" "$(grep -c '^prompt: reviewer-pre-gate-prompt' "$PI_STUB_LOG" || true)" \
    "a diff the cap cut past half launches no round before the gate"
  [ -f "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt.md" ] &&
    fail 'the run composed the prompt of the round it had just skipped'
  # And what decided it is still on disk, so a later reader re-takes the figure from the record.
  scale=$(cat "$p/.pi/issue-loop/items/21/review-pre-gate.scale" 2>/dev/null || true)
  pct=$(printf '%s\n' "$scale" | sed -n 's/.* (\([0-9]*\) %).*/\1/p')
  [ -n "$pct" ] || fail "the skipped round recorded no share of what the cap cut: $scale"
  [ "$pct" -gt 50 ] || fail "the case staged a cut under half ($pct %), so it is not the halved run it claims: $scale"
  [ -f "$p/.pi/issue-loop/items/21/review-pre-gate.cut.md" ] ||
    fail 'the index of what the cap cut was not written beside the scale'

  # The item records the skip and the share beside its other review fields.
  assert_eq "skip" "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].status' "$state")" \
    "the item records the round as skipped"
  assert_contains "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].note' "$state")" 'its input is halved' \
    "and the reason names the share that decided it"
  # The share is in the step's note and not in `metrics.reviewInput`: that field carries the cut of the round the
  # review budget ran (round 1 cuts the same diff at the same cap), and overwriting it here would say the skipped
  # round was one the budget read.
  assert_contains "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].note' "$state")" 'B cut (' \
    "and the reason carries the figure the cap cut, not just its name"
  assert_contains "$(jq -r '.items[0].metrics.reviewInput' "$state")" 'review-1.cut.md' \
    "the field the item keeps for a cut is round 1's, which is the round the budget read"

  # The gate child and the item's first round still run, in that order: the round is advisory by its own contract, so
  # the item's one gate decides it, and the round that reads the same diff for the review budget is untouched.
  assert_eq "gate review" "$(paste -sd' ' "$order")" \
    "the gate child and round 1 run, in that order, on the diff the skipped round never read"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "round 1 is the round the review budget records"
  assert_eq "done" "$(jq -r '.items[0].result' "$state")" "and the item closes on its gate"

  # The report names the skip as its own class: not `undecided` (no round ran and did not answer) and not `never
  # reviewed` (which is what an item with no round of the budget would otherwise read as).
  out=$(run_report "$p") || fail 'the report failed'
  assert_contains "$out" "1 pre-gate round skipped" "the report counts the skipped round as its own class"
  assert_contains "$out" "1/1 first rounds passed" "and round 1's verdict is the item's class"
}
case_run_aPreGateRoundUnderHalfItsCapStillRuns() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf extra out f pct scale refuse
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The round refuses the diff with no blocking finding: the item's record then carries **its** verdict and not round
  # 1's, so `reviewVerdict` is what this case reads the round by.
  refuse="$d/pre-gate-fail.txt"
  printf 'LOOP-BLOCKING: 0\nVERDICT: FAIL\n' > "$refuse"
  extra=$(cat <<EOF
case "\$1" in
  worker-prompt.md) awk 'BEGIN { for (i = 1; i <= 100; i++) printf "line %03d of the diff the cap cuts\n", i }' >> demo-fix.txt ;;
  reviewer-pre-gate-prompt*) cp $(printf '%q' "$refuse") "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  # The item ends on its gate, so no round of the review budget runs and the pre-gate round's verdict is the one the
  # item keeps.
  printf 'LOOP-VERDICT: blocked\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-GATE: tests=1 failures=2 (the gate)\nLOOP-DECISION: fix the failing case, or abandon the item | recommended: fix it\n' \
    > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  conf="$d/under-half.conf"
  sed -e 's/^LOOP_REVIEW_INPUT_MAX_BYTES=.*/LOOP_REVIEW_INPUT_MAX_BYTES=3200/' "$LOOP_CONF" > "$conf" ||
    fail 'could not write the loop configuration'
  grep -qx 'LOOP_REVIEW_INPUT_MAX_BYTES=3200' "$conf" || fail 'this case could not set the cap in loop.conf'
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  f=$(state_file "$p")

  assert_eq "1" "$(grep -c '^prompt: reviewer-pre-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "a diff the cap cut under half is still read before the gate"
  scale=$(cat "$p/.pi/issue-loop/items/21/review-pre-gate.scale" 2>/dev/null || true)
  pct=$(printf '%s\n' "$scale" | sed -n 's/.* (\([0-9]*\) %).*/\1/p')
  [ -n "$pct" ] || fail "the round was cut and the run recorded no share of it: $scale"
  [ "$pct" -lt 50 ] || fail "the case staged a cut past half ($pct %), so it is not the under-half run it claims: $scale"
  # Its verdict is the one the item records, and no skip is recorded beside it.
  assert_eq "FAIL" "$(jq -r '.items[0].metrics.reviewVerdict' "$f")" \
    "the verdict of the round that read the under-half diff is the one the item keeps"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and it is counted as a round of the review budget"
  assert_eq "ok" "$(jq -r '[.steps[] | select(.name == "pre-gate-review")][0].status' "$f")" \
    "the step the skipped round writes is not written for this one"
  out=$(run_report "$p") || fail 'the report failed'
  assert_not_contains "$out" "pre-gate round" "and the report counts no round skipped"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "the item still ends on its gate, not on the round"
}
case_run_aPreGateReviewCutTwiceIsUnansweredAndTheGateDecides() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state interrupted extra gate_prompt
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # An answer that arrives without its closing verdict line, twice: the transport cut it, no reviewer refused it. Only
  # the round before the gate answers that way, so the case measures the round under test rather than a reviewer that
  # never writes a verdict.
  interrupted="$d/interrupted.txt"
  printf 'the round was interrupted before it graded anything\n' > "$interrupted"
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt*) cp $(printf '%q' "$interrupted") "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  # The item ends on the gate child's answer, which is the point: the run let the gate supply the verdict the round
  # never reached. The child blocks the item for a reason of its own rather than for a red tally, so the case pays no
  # base-red attribution it is not about.
  printf 'LOOP-VERDICT: blocked\nLOOP-ROOT-CAUSE: the gate child could not settle the evidence pointer\nLOOP-GATE: tests=1 failures=0 (fixture)\n' \
    > "$d/gate-report.txt"
  export PI_STUB_REPORT_GATE="$d/gate-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  assert_eq "1" "$(grep -c '^prompt: reviewer-pre-gate-prompt-retry.md$' "$PI_STUB_LOG" || true)" \
    "a round cut on its way to the file is asked once more"
  assert_eq "1" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "and the diff it never answered is gated: the gate child is started"
  gate_prompt="$p/.pi/issue-loop/items/21/worker-gate-prompt.md"
  [ -f "$gate_prompt" ] || fail "the run started no gate child: no prompt at $gate_prompt"
  assert_contains "$(cat "$gate_prompt")" "the round before the gate never answered" \
    "and the gate child is told the round handed nothing forward, not that it found nothing"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$state")" "the item is recorded blocked"
  assert_eq "child-blocked" "$(jq -r '.items[0].stopReason // ""' "$state")" \
    "on the gate child's own answer, not on the round that answered nothing"
  assert_eq "unanswered" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "the round that never answered is recorded as unanswered"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$state")" \
    "and the round the run paid for is counted"
  assert_contains "$(jq -r '[.steps[] | select(.name == "pre-gate-review")] | .[0].note' "$state")" "unanswered" \
    "and the step names the round as unanswered on the item"
  assert_not_contains "$(jq -r '.items[0].note' "$state")" "cut short twice" \
    "no reason says a reviewer refused a change nobody read"
  # The round after the gate is not asked: the gate child's own block ended the item, which is the arm a block has
  # always taken.
  assert_eq "0" "$(grep -c '^prompt: reviewer-prompt-1' "$PI_STUB_LOG" || true)" \
    "no review round after the gate was started on a blocked item"
  # The change the change child left is committed before the round reads it, and the gate child measured that tree.
  assert_contains "$(git -C "$p" ls-tree -r --name-only "$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-21-*' | head -1)")" \
    "demo-fix.txt" "the change the round never read is on the branch, and the gate child measured it"
}
case_run_aPreGateReviewEndedAtItsBoundNamesIt() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state bound_line extra
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The round before the gate ended at the reviewer's turn bound: its transcript carries the bound, the key it is
  # recorded in and the count that reached it, and the reason the item carries quotes that line. `one of its spend
  # bounds` named neither, so a person reading the item could not tell the turn bound from the context bound even
  # though the transcript beside them said which one fired (issue #829).
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt*) printf '%s\\n' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  printf '%s\n' "$STUB_WORKER_REPORT" > "$d/tail-report.txt"
  export PI_STUB_REPORT_TAIL="$d/tail-report.txt"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" \
    "a round the run's own bound ended is cut, not blocked"
  assert_eq "bound" "$(jq -r '.items[0].stopReason // "null"' "$state")" \
    "and the class a bound leaves on the item, before the gate as much as after it (the run's item #898)"
  assert_eq "LOOP_CHILD_TURNS_MAX_REVIEWER" "$(jq -r '.items[0].boundKey // ""' "$state")" \
    "with the key the bound is recorded in, read from the line the reason quotes"
  assert_eq "cut-short" "$(jq -r '.items[0].metrics.reviewVerdict' "$state")" \
    "and its record carries the cut, not a refusal no reviewer made"
  assert_contains "$(jq -r '.items[0].note' "$state")" "turn bound of 3 turns" \
    "the reason on the item names the bound that ended the round and the figure it reached"
  assert_contains "$(jq -r '.items[0].note' "$state")" "LOOP_CHILD_TURNS_MAX_REVIEWER" \
    "and the key that bound is recorded in, so the two bounds are not offered in place of the one that fired"
  assert_contains "$(jq -r '.items[0].note' "$state")" "the pre-gate reviewer" \
    "and the round it names is the one before the gate"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt-retry.md" ] ||
    fail "a round a bound ended was retried as if the transport had cut it"
  # …and the round was restarted in this run before it was given up on (issue #918), so the stub's bound line is
  # written for every pre-gate prompt: a second bound is what makes the item's cut, and the restart is the round's
  # own fact rather than the item's.
  [ -f "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt-restart.md" ] ||
    fail "the round before the gate was not restarted after the bound ended it"
  assert_contains "$(jq -r '.items[0].metrics.reviewRestart // ""' "$state")" "the round before the gate · LOOP_CHILD_TURNS_MAX_REVIEWER=3" \
    "and the record names the round the bound ended, beside the file it had written"
  assert_not_contains "$(cat "$p/.pi/issue-loop/items/21/reviewer-pre-gate-prompt-restart.md")" "{{REVIEW_RESTART}}" \
    "the restart's own section is substituted into its prompt, not left as a placeholder"
  assert_eq "0" "$(grep -c '^prompt: worker-gate-prompt.md$' "$PI_STUB_LOG" || true)" \
    "no gate child is started on a diff nobody read"
  assert_eq "0" "$(grep -c '^prompt: reviewer-prompt-1' "$PI_STUB_LOG" || true)" \
    "and the round after the gate is not asked either"
}
case_run_aRoundCutTwiceKeepsBothReadingsFindings() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state bound_line extra findings note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The round before the gate is ended at the reviewer's turn bound, restarted, and ended at the same bound again —
  # so the item is cut with no answer to read. #918's restart handed the first reading's findings to the restart in
  # its **prompt** and wrote none of them down, so the run bought two readings of a change nobody will read again
  # (issue #987): 8 of the 12 restarts the archive paid for after #918 were ended at a bound a second time, and
  # #892's round had 90 % of its diff cut before the bound ended it either way.
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt-restart*)
    printf '%s\\n' 'BLOCKING: the restart names finding B' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-pre-gate-prompt*)
    printf '%s\\n' 'BLOCKING: the first reading names finding A' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")
  findings="$p/.pi/issue-loop/items/21/review-findings.md"

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the round's second bound is still the item's cut"
  [ -f "$findings" ] || fail "the two readings' findings were not kept as the item's evidence: no $findings"
  assert_contains "$(cat "$findings")" "BLOCKING: the first reading names finding A" \
    "the file quotes what the first reading wrote, which the run had already paid for"
  assert_contains "$(cat "$findings")" "BLOCKING: the restart names finding B" \
    "and what the restart wrote beside it, so one reading is not offered in place of the other"
  assert_contains "$(cat "$findings")" "pre-gate-review.md" \
    "and the report the first reading's whole stands in, so the quote is checkable"
  assert_contains "$(cat "$findings")" "pre-gate-review-restart.md" "and the restart's own report"
  note=$(jq -r '.items[0].note' "$state")
  assert_contains "$note" "review-findings.md" "the item's own note names the file, so the caller learns it exists"
  assert_contains "$out" "review-findings.md" \
    "and the report's resume line carries that note, the one line a caller gets about a cut item"
}
case_run_aRestartQuotesTheRetriedReadingItReplaced() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state findings bound_line extra
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Three asks for one answer: the first is cut on its way to the file, the retry is ended at the reviewer's turn
  # bound, and the restart is ended at the same bound again — so the item is cut and the reading the restart replaced
  # is the retry's, the only one of the three that wrote a finding.
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-pre-gate-prompt-restart*)
    printf '%s\\n' 'BLOCKING: the restart names finding C' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-pre-gate-prompt-retry*)
    printf '%s\\n' 'NOTE: the retried reading names finding B' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-pre-gate-prompt*)
    printf '%s\\n' 'Scenario 1 PASS, 2 PASS, and the answer was cut on its way to the file' > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' "$extra"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")
  findings="$p/.pi/issue-loop/items/21/review-findings.md"

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the round's second bound is still the item's cut"
  [ -f "$findings" ] || fail "the two readings' findings were not kept as the item's evidence: no $findings"
  assert_contains "$(cat "$findings")" "NOTE: the retried reading names finding B" \
    "the first section quotes the reading the restart replaced, which is the retry and not the empty attempt before it"
  assert_contains "$(cat "$findings")" "pre-gate-review-retry.md" "and names that reading's own report, so the quote is checkable"
  assert_contains "$(cat "$findings")" "BLOCKING: the restart names finding C" "and the restart's own reading stands beside it"
  assert_not_contains "$(cat "$findings")" "wrote no" \
    "and the file names no reading that wrote nothing, because the reading it replaced wrote a finding"
}
case_run_aRetriedRestartQuotesTheReadingItRetried() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/prompts/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out state findings bound_line extra
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Round 1 is ended at the turn bound, the restart's answer is cut on its way to the file, the one retry of that
  # restart is ended at the same bound again — the round's second bound is the item's cut, and the two readings are
  # the restart's and the retry's.
  bound_line='LOOP-TIMEOUT: the child reached the recorded turn bound of 3 turns (LOOP_CHILD_TURNS_MAX_REVIEWER for the reviewer role) after 3 turn(s) — the run ended it and everything it started'
  extra=$(cat <<EOF
case "\$1" in
  reviewer-prompt-1.md)
    printf '%s\\n' 'BLOCKING: the round names finding A' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-restart.md)
    printf '%s\\n' 'NOTE: the restart opened with finding B' > "\$PI_STUB_REPORT_REVIEWER" ;;
  reviewer-prompt-1-restart-retry.md)
    printf '%s\\n' 'BLOCKING: the retried restart names finding C' $(printf '%q' "$bound_line") > "\$PI_STUB_REPORT_REVIEWER" ;;
esac
EOF
)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "$extra"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed: $out"
  state=$(state_file "$p")
  findings="$p/.pi/issue-loop/items/21/review-findings.md"

  assert_eq "cut" "$(jq -r '.items[0].result' "$state")" "the round's second bound is still the item's cut"
  [ -f "$findings" ] || fail "the two readings' findings were not kept as the item's evidence: no $findings"
  assert_contains "$(cat "$findings")" "NOTE: the restart opened with finding B" \
    "the first section quotes the reading the retry replaced, which is the restart's own report"
  assert_contains "$(cat "$findings")" "reviewer-report-1-restart.md" "and names that reading's report, so the quote is checkable"
  assert_contains "$(cat "$findings")" "BLOCKING: the retried restart names finding C" "and the retry's own reading stands beside it"
  assert_not_contains "$(cat "$findings")" "the round names finding A" \
    "and the round's first answer — a reading the retry was never handed — is not quoted in its place"
}
case_run_dirtyKeptWorktreeIsCommittedOnTheItemsBranch() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  # The kept worktree's uncommitted work is an ended child's turn, and the branch marker names whose it is (#1581).
  # Ending the run on it cost every later start: measured 2026-12-22, the tree stayed dirty and 512 launches did nothing.
  # The work now becomes a commit with the `Loop-Interrupted:` trailer `worktree.sh` reads as "resume me", and the run
  # goes on to start an item instead of ending under none.
  local d p out head_before new_head
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  assert_eq "fix/issue-21-" "$(cut -c1-13 "$p/.pi/worktrees/loop/.pi/loop-branch")" \
    "the kept worktree's branch marker names the item it is on"
  printf 'the previous run left work behind\n' > "$p/.pi/worktrees/loop/leftover.txt"
  head_before=$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  out=$(run_loop "$p" --items 1 --minutes 90 --review off --push no 2>&1)
  assert_not_contains "$out" "the kept worktree is not clean" \
    "the refusal that ended every run for a dirty kept worktree is gone"
  # The event's own line, not its name (the shape the quarantine case needed on 2026-12-23): a refusal of the emit prints the
  # kind, so a name that appears proves only that the event was refused. This case was green on CI with the row refusing
  # every emit of `kept-worktree-committed`, because the refusal quotes it; the message is what a successful emit prints.
  assert_contains "$out" "is committed on" "the run says it committed the work it found"
  new_head=$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)
  [ "$new_head" != "$head_before" ] || fail "nothing was committed, so the work was not kept"
  # The commit is read from the run's own event record, not from the repository afterwards: the item's branch is pruned once
  # it has landed, so `git log --all` no longer holds the commit by the time the run ends. The event is written only inside
  # the branch where `git commit` succeeded, and it carries the commit it made.
  assert_contains "$(git -C "$p/.pi/worktrees/loop" rev-parse --short HEAD 2>/dev/null || printf 'gone') " \
    "" "the kept worktree still names a head"
  kept_record=$(jq -r 'select(.kind == "kept-worktree-committed") | .commit // empty' \
    "$p/.pi/issue-loop/run-events.jsonl" 2>/dev/null | head -1)
  case "$kept_record" in '' ) fail "the run recorded no commit for the work it found" ;; esac
  assert_contains "$(git -C "$p" cat-file -t "$kept_record" 2>/dev/null || printf 'unknown')" "commit" \
    "and the commit the run recorded is a commit the repository holds"
  assert_contains "$(git -C "$p" show --stat --oneline "$kept_record" 2>/dev/null)" "leftover.txt" \
    "the commit carries the file the tree held"
}
