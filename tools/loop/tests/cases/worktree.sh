#!/usr/bin/env bash
# The cases of group `worktree`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'worktree#seedsAllFourInputs'
  printf '%s\n' 'worktree#checksOutTheSubmoduleTheLoopConfigNames'
  printf '%s\n' 'worktree#checksOutTheNewPinWhenItReusesTheWorktree'
  printf '%s\n' 'worktree#placesAPinOnlyTheRootCheckoutHolds'
  printf '%s\n' 'worktree#oneBranchPerItemOffTheBase'
  printf '%s\n' 'worktree#refusesWhenMainAdvanced'
  printf '%s\n' 'worktree#keepsByDefaultAndRemovesOnRequest'
  printf '%s\n' 'worktree#aSecondSlotHasItsOwnTree'
  printf '%s\n' 'worktree#keepsSourcesNotBuildOutput'
  printf '%s\n' 'worktree#noPushWithoutTheFlag'
  printf '%s\n' 'worktree#aDiffIsPublishedAsAPullRequestWhenAsked'
  printf '%s\n' 'worktree#anUnreachableForgeCostsTheItemNothing'
  printf '%s\n' 'worktree#pushSkipsABranchItAlreadyMerged'
  printf '%s\n' 'worktree#publishesTheBaseItLandedOn'
  printf '%s\n' 'worktree#theBranchIsRebasedOntoTheBaseBeforeItIsPublished'
  printf '%s\n' 'worktree#aRejectedPushIsRecordedOnTheItem'
  printf '%s\n' 'worktree#reusesABranchThatCarriesNoWorkOfItsOwn'
  printf '%s\n' 'worktree#reusesABranchWhoseWorkAlreadyLanded'
  printf '%s\n' 'worktree#refusesABranchCarryingAPreviousAttempt'
  printf '%s\n' 'worktree#continuesAFinishedAttemptOnItsOwnBranch'
  printf '%s\n' 'worktree#setsAsideABlockedAttemptAndStartsFresh'
  printf '%s\n' 'worktree#doesNotAdoptAChangeCreditedToAnotherIssue'
  printf '%s\n' 'worktree#refusesABranchWhoseReviewFailed'
  printf '%s\n' 'worktree#refusesABranchWhoseReviewRoundNeverAnswered'
  printf '%s\n' 'worktree#aRepairedRefusalDoesNotKeepALandedBranch'
  printf '%s\n' 'worktree#refusesToMergeOverADirtyProjectTree'
  printf '%s\n' 'worktree#theLandingDecidesByTheReadingItIsHanded'
  printf '%s\n' 'worktree#theRefusalNamesThePathsTheRecordCarries'
  printf '%s\n' 'worktree#refusesToReplayABranchTheBaseDoesNotDescendFrom'
  printf '%s\n' 'worktree#refusesToMergeIntoATreeOffTheBaseBranch'
  printf '%s\n' 'worktree#theNamedChangeIsCopiedIntoTheItem'
  printf '%s\n' 'worktree#aChangeTheBaseCarriesIsUsedAsItStands'
  printf '%s\n' 'worktree#aMissingChangeRefusesTheItem'
  printf '%s\n' 'worktree#aSetAsideBranchWhosePatchesLandedIsRemoved'
  printf '%s\n' 'worktree#aSetAsideBranchThatCarriesWorkIsNamedNotRemoved'
  printf '%s\n' 'worktree#aKeptAttemptSetIsBounded'
  printf '%s\n' 'worktree#aShellSuiteLogIsAVerificationRecord'
  printf '%s\n' 'worktree#anInterruptedCommitIsNamedAsTheRunsOwn'
  printf '%s\n' 'worktree#aSingleCasesLogIsNotTheChangesGate'
  printf '%s\n' 'worktree#anIdeBuildDirectoryDoesNotBlockTheMerge'
  printf '%s\n' 'worktree#aTrackedEditStillBlocksTheMerge'
  printf '%s\n' 'worktree#theGatesTallyTravelsWithTheChangeItMeasured'
  printf '%s\n' 'worktree#aBranchWhoseRunEndedBlockedIsNotAdoptable'
  printf '%s\n' 'worktree#setsAsideAReworkCutBranchAndStartsFresh'
  printf '%s\n' 'worktree#theWorktreeAndTheItemStartAreTheArmsOwnBody'
  printf '%s\n' 'worktree#aFailedRequestReadIsRetriedBeforeBranchesAreKept'
}

case_worktree_theWorktreeAndTheItemStartAreTheArmsOwnBody() {
  # files: tools/loop/layout.tsv tools/loop/phases.tsv tools/loop/run.sh tools/loop/worktree-arm.sh
  # The `worktree` row names the file whose body performs the phase (issue #1185). The run's own tree and each
  # item's start — the dirty-tree refusals, the kept patch, the branch the item owns and the pin the attempt is
  # placed at — left the entry for `worktree-arm.sh`, and the entry keeps the `progress` sites that report them.
  local arm owner run
  arm="$LOOP_ENGINE/worktree-arm.sh"
  run="$LOOP_ENGINE/run.sh"
  [ -f "$arm" ] || fail "the worktree arm is not beside the entry"
  assert_eq "2" "$(grep -c -E '^(worktree_phase|item_start_phase)\(\)' "$arm")" \
    "the arm holds the two bodies the row names"
  assert_eq "1" "$(grep -c -x 'source "\$here/worktree-arm.sh"' "$run")" "the entry sources the arm"
  assert_eq "1" "$(grep -c -x 'worktree_phase' "$run")" "the entry enters the run's tree through the arm"
  assert_eq "1" "$(grep -c -x '  item_start_phase "\$issue"' "$run")" \
    "the entry enters each item's start through the arm"
  owner=$(awk -F'\t' '$1 == "worktree" { print $2 }' "$LOOP_ENGINE/phases.tsv")
  assert_eq "worktree-arm.sh" "$owner" "the phase's row names the file that performs it"
  # The edges the body took are values now: bash does not carry `continue` or `break` through a function call, so the
  # arm takes neither and the entry's site maps the status back onto the loop. 100.1 mutates one of these returns.
  assert_eq "0" "$(grep -c -E '^[[:space:]]*continue[[:space:]]*$' "$arm")" \
    "the arm takes no loop edge of its own"
  assert_eq "5" "$(grep -c -E '^[[:space:]]*return 1[[:space:]]*$' "$arm")" \
    "the five next-candidate arms hand back 1"
  assert_eq "4" "$(grep -c -E '^[[:space:]]*return 2[[:space:]]*$' "$arm")" \
    "the four stops hand back 2"
  assert_eq "1" "$(grep -c -x '    1) continue ;;' "$run")" "the site maps 1 back onto continue"
  assert_eq "1" "$(grep -c -x '    2) break ;;' "$run")" "the site maps 2 back onto break"
  return 0
}
case_worktree_aSecondSlotHasItsOwnTree() {
  # files: tools/loop/loop.conf tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w2 out
  p=$(new_project)
  init_state "$p" 1 90
  # Slot 2 is a run of its own with its own state (issue #1402), so its worktree reads run-2.json rather than slot 1's.
  run_state "$p" init --items 1 --minutes 90 --slot 2 >/dev/null || fail "slot 2 state init failed"
  # Slot 1 is the tree the engine has always held; slot 2 is a tree of its own (issue #1402), because two items in one
  # checkout are two writers — the gate, the worker and the landing all touch the same tree.
  run_worktree "$p" create --branch loop-one >/dev/null || fail "worktree create for slot 1 failed"
  [ -d "$p/.pi/worktrees/loop" ] || fail "slot 1 has no worktree"
  out=$(run_worktree "$p" --slot 2 create --branch loop-two 2>&1) || fail "worktree create for slot 2 failed: $out"
  w2="$p/.pi/worktrees/item-2"
  [ -d "$w2" ] || fail "slot 2 has no worktree: $out"
  git -C "$p" worktree list --porcelain | grep -qxF "worktree $w2" || fail "slot 2's tree is not this repository's worktree"
  [ -d "$p/.pi/worktrees/loop" ] || fail "creating slot 2 removed slot 1's tree"
  [ "$(git -C "$w2" rev-parse --abbrev-ref HEAD)" = "loop-two" ] || fail "slot 2 is not on the branch it was created with"
  [ "$(git -C "$p/.pi/worktrees/loop" rev-parse --abbrev-ref HEAD)" = "loop-one" ] ||
    fail "slot 1's branch moved when slot 2 was created"
  # The ceiling the project records is the one a slot is refused above, and the refusal names the key.
  out=$(run_worktree "$p" --slot 3 create --branch loop-three 2>&1) && fail "a slot above LOOP_SLOTS was created: $out"
  assert_contains "$out" "above LOOP_SLOTS=" "the refusal names the key it read: $out"
  [ ! -d "$p/.pi/worktrees/item-3" ] || fail "the refused slot left a tree behind"
  return 0
}

case_worktree_seedsAllFourInputs() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  [ -d "$w" ] || fail "the worktree does not exist"
  [ -s "$w/app/src/main/cpp/libosmscout/CMakeLists.txt" ] || fail "the submodule directory is not populated in the worktree"
  [ -f "$w/local.properties" ] || fail "local.prop* was not copied into the worktree"
  [ -f "$w/.pi/skills/openspec-apply-change/SKILL.md" ] || fail "the gitignored skill the child is given was not copied into the worktree"
  [ -e "$w/.pi/skills/fix-loop" ] && fail "the engine still seeds a retired, versioned skill into the worktree"
  assert_contains "$(cat "$w/.pi/loop-env.sh")" "VCPKG_ROOT" "the dependency root is exported from a file, not a symlink"
}
case_worktree_checksOutTheSubmoduleTheLoopConfigNames() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p d nested conf out
  p=$(new_project); d=$(scratch)
  nested="$d/nested"; mkdir -p "$nested"
  printf 'the vendored source\n' > "$nested/vendored.txt"
  git -C "$nested" init -q -b main >/dev/null 2>&1 || fail "could not create the nested repository"
  git -C "$nested" add -A >/dev/null 2>&1
  git -C "$nested" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm init >/dev/null 2>&1 ||
    fail "could not commit in the nested repository"
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest -c protocol.file.allow=always \
    submodule add -q "$nested" vendor/lib >/dev/null 2>&1 || fail "could not add the submodule"
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm "the submodule" >/dev/null 2>&1 ||
    fail "could not commit the submodule"
  # the loop's configuration decides which path is checked out: the copy names a path of its own, and the
  # test repository's `.gitmodules` declares exactly that path
  conf="$d/loop.conf"
  sed -e 's|^LOOP_SUBMODULE_PATH=.*|LOOP_SUBMODULE_PATH="vendor/lib"|' "$LOOP_CONF" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # the fixture's submodule is a local path, which git refuses to clone without allowing the file protocol
  export GIT_ALLOW_PROTOCOL=file

  init_state "$p" 1 90
  out=$(run_worktree "$p" create --branch loop-test 2>&1) || fail "worktree create failed: $out"
  [ -s "$p/.pi/worktrees/loop/vendor/lib/vendored.txt" ] ||
    fail "the submodule the configuration names was not checked out: $out"
}
case_worktree_checksOutTheNewPinWhenItReusesTheWorktree() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt old new out
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  # The previous branch's pin, which is the base the kept worktree is left on.
  git -C "$p/app/src/main/cpp/libosmscout" checkout -q "$SUB_FIRST"
  git -C "$p" commit -qam 'the pin the previous branch recorded' ||
    fail "could not commit the previous pin"
  old=$(git -C "$p" rev-parse HEAD)
  run_worktree "$p" create --base "$old" --branch loop-prev >/dev/null 2>&1 ||
    fail "the first worktree create failed"
  # The new base records the other commit, which is what the base moving a gitlink does.
  git -C "$p/app/src/main/cpp/libosmscout" checkout -q "$SUB_SECOND"
  git -C "$p" commit -qam 'the pin this base records' || fail "could not commit the new pin"
  new=$(git -C "$p" rev-parse HEAD)
  # The kept worktree is clean on the previous pin before it is reused — the state the run's pre-flight accepts.
  submodule_in_worktree "$wt" "$SUB_FIRST"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the fixture leaves the kept worktree clean on the previous pin"
  assert_eq "$SUB_SECOND" "$(git -C "$p" rev-parse "$new:app/src/main/cpp/libosmscout")" \
    "the fixture's two bases pin different commits"
  init_state "$p" 1 90
  out=$(run_worktree "$p" create --base "$new" --branch loop-next 2>&1) ||
    fail "the reused worktree was not created: $out"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the reused worktree is the tree the new base records"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "on the pin the new base records"
  # The refusal the run died on is `start-item`'s, over the tree `create` left behind (issue #309).
  out=$(run_worktree "$p" start-item 21 demo 2>&1) || fail "no item can start on the reused worktree: $out"
}
case_worktree_placesAPinOnlyTheRootCheckoutHolds() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt pin out
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  # A commit made in the root tree's module and never pushed: the module's origin is the fixture's own repository,
  # which does not carry it — the state a bump leaves behind when the parent commit lands first.
  printf 'a pin no remote carries\n' >> "$p/app/src/main/cpp/libosmscout/CMakeLists.txt"
  git -C "$p/app/src/main/cpp/libosmscout" -c user.email=selftest@example.invalid -c user.name=selftest \
    commit -qam 'the unpublished pin' >/dev/null 2>&1 || fail "could not commit the unpublished pin"
  pin=$(git -C "$p/app/src/main/cpp/libosmscout" rev-parse HEAD)
  git -C "$p" commit -qam 'the pin only this clone holds' >/dev/null 2>&1 || fail "could not record the pin"
  git -C "$d/sub" cat-file -e "$pin" 2>/dev/null && fail "the fixture's pin is on the module's origin after all"
  init_state "$p" 1 90
  out=$(run_worktree "$p" create --branch loop-test 2>&1) || fail "worktree create failed: $out"
  assert_contains "$out" "placed from the root checkout" "the placement says where the pin came from"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the worktree is clean after the placement"
  assert_eq "$pin" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" "on the pin the base records"
  return 0
}
case_worktree_oneBranchPerItemOffTheBase() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  base=$(git -C "$p" rev-parse HEAD)
  init_state "$p" 2 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1) || fail "the first item did not start: $out"
  assert_eq "fix/issue-21-demo" "$(git -C "$w" branch --show-current)" "the item's branch"

  # one writer per tree: the next item refuses while the first item's tree is dirty
  printf 'wip\n' > "$w/wip.txt"
  out=$(run_worktree "$p" start-item 22 other 2>&1); status=$?
  assert_eq "5" "$status" "a dirty tree refuses the next item"
  assert_contains "$out" "not clean" "the refusal says why"
  rm -f "$w/wip.txt"

  run_worktree "$p" start-item 22 other >/dev/null || fail "the second item did not start"
  [ -n "$(git -C "$p" branch --list 'fix/issue-22-other')" ] || fail "the second branch was not created"
  git -C "$p" merge-base --is-ancestor "$base" fix/issue-21-demo || fail "item 21 does not descend from the run's base"
  git -C "$p" merge-base --is-ancestor "$base" fix/issue-22-other || fail "item 22 does not descend from the run's base"
  return 0
}
case_worktree_reusesABranchThatCarriesNoWorkOfItsOwn() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  # the previous run left the branch behind with nothing committed on it, and the base has moved on: the
  # item must be workable again, or a blocked item could never be retried (issue #170)
  printf 'the next commit\n' > "$p/advanced.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm advanced >/dev/null 2>&1 || fail "could not advance the base"
  base=$(git -C "$p" rev-parse HEAD)
  run_state "$p" init --items 1 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1) || fail "a branch carrying no work was refused: $out"
  assert_contains "$out" "reused" "the run says the branch was reused"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts exactly at the new base"
}
case_worktree_reusesABranchWhoseWorkAlreadyLanded() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  landed_branch "$p" 21 demo >/dev/null
  base=$(git -C "$p" rev-parse main)
  run_state "$p" init --items 1 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  out=$(run_worktree "$p" start-item 21 demo 2>&1) ||
    fail "a branch whose work the base already carries was refused: $out"
  assert_contains "$out" "reused" "the run says the branch was reused"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts exactly at the base"
}
case_worktree_refusesABranchCarryingAPreviousAttempt() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  # the previous attempt archived its change and never verified it: that commit is the attempt's only record,
  # so starting over would throw the change away and the item is refused instead
  mkdir -p "$w/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  printf 'the previous attempt\n' > "$w/attempt.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "5" "$status" "a branch that carries an archived change refuses the item"
  assert_contains "$out" "carries commits the base does not" "the refusal says why"
  assert_contains "$out" "the previous attempt" "and names the commit it would throw away"
  assert_eq "$(git -C "$w" rev-parse fix/issue-21-demo)" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "the branch is left where it was"
}
case_worktree_continuesAFinishedAttemptOnItsOwnBranch() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # A finished attempt whose request the forge will not take because the base moved under it (#1586): the branch's
  # archived change is the attempt's verdict, so starting over would discard it and refusing leaves the request DIRTY
  # for ever. Asked for by the caller that read the refusal, the item starts *on its own branch* and the tree is that
  # branch's head — the worker's first turn is the rebase, not a fresh implementation.
  local p w out status attempt
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  mkdir -p "$w/openspec/changes/archive/2026-01-01-fix-attempted"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-01-fix-attempted/proposal.md"
  printf 'the previous attempt\n' > "$w/attempt.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the previous attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the previous attempt"
  attempt=$(git -C "$w" rev-parse HEAD)
  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "5" "$status" "without the flag the finished attempt is still refused"
  out=$(run_worktree "$p" start-item 21 demo --attempt fix/issue-21-demo 2>&1); status=$?
  assert_eq "0" "$status" "asked for by name, the attempt is continued: $out"
  assert_contains "$out" "rework" "the run says the start continues the attempt"
  assert_eq "$attempt" "$(git -C "$w" rev-parse HEAD)" \
    "the tree is the attempt's own head, so its first turn is the rebase"
  assert_eq "$attempt" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "and the branch still carries the attempt's commit"
}
case_worktree_setsAsideABlockedAttemptAndStartsFresh() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status attempt left_branch base
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  printf 'the blocked attempt\n' > "$w/attempt.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the blocked attempt (#21)" >/dev/null 2>&1 ||
    fail "could not commit the blocked attempt"
  attempt=$(git -C "$w" rev-parse HEAD)
  base=$(run_state "$p" get run.base)

  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "0" "$status" "a blocked attempt's branch does not park the item: $out"
  assert_contains "$out" "set-aside:" "the run says what it did with the branch"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts at the run's base instead"
  left_branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*')
  [ -n "$left_branch" ] || fail "the blocked attempt's branch was not kept: $(git -C "$p" branch --list 'fix/issue-21-*')"
  assert_eq "$attempt" "$(git -C "$p" rev-parse "$left_branch")" \
    "the commits are kept under the name the run gives them"
  assert_eq "$base" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "and the item's own branch was recreated from the base"
}
case_worktree_setsAsideAReworkCutBranchAndStartsFresh() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status base leftover
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"
  mkdir -p "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence"
  printf 'archived\n' > "$w/openspec/changes/archive/2026-01-01-fix-reworked/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/TEST-reworked.xml"
  printf 'The run announced review round 1 of this change before its reviewer started.\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-round-1-requested.md"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-failed-round-1.md"
  printf 'The reviewer refused this change in review round 1, and the run ended the rework of that\nrefusal at a bound it records.\n' \
    > "$w/openspec/changes/archive/2026-01-01-fix-reworked/evidence/review-round-1-rework-cut.md"
  printf 'the rework the bound ended\n' > "$w/reworked.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the reworked change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the reworked change"
  base=$(run_state "$p" get run.base)

  out=$(run_worktree "$p" start-item 21 demo 2>&1); status=$?
  assert_eq "0" "$status" "a branch whose rework a bound ended does not park the item: $out"
  assert_contains "$out" "set-aside:" "the run says what it did with the branch"
  assert_eq "$base" "$(git -C "$w" rev-parse HEAD)" "the item starts at the run's base instead"
  leftover=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-21-*')
  [ -n "$leftover" ] || fail "the cut rework's branch was not kept: $(git -C "$p" branch --list 'fix/issue-21-*')"
  assert_eq "$base" "$(git -C "$p" rev-parse fix/issue-21-demo)" \
    "and the item's own branch was recreated from the base"
}
case_worktree_aSetAsideBranchWhosePatchesLandedIsRemoved() {
  # files: tools/loop/lib.sh tools/loop/worktree.sh tools/loop/loop-clean.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p set_aside out
  p=$(new_project)
  landed_branch "$p" 21 demo >/dev/null || fail "could not land the attempt's patch"
  # the run's recorded base is the base the sweep reads: it is taken after the landing, so the patch the base
  # carries is the one this case is about (the sweep compares against the base the run recorded, not an older pin)
  init_state "$p" 1 90
  set_aside="loop/leftover/issue-21-demo-20260101T000000Z"
  git -C "$p" branch "$set_aside" fix/issue-21-demo >/dev/null 2>&1 || fail "could not set the attempt aside"

  out=$(run_worktree "$p" prune-landed 2>&1) || fail "the read-only sweep failed: $out"
  assert_contains "$out" "would remove $set_aside" "a set-aside branch whose patches are in the base is swept"
  out=$(run_clean "$p" 2>&1) || fail "the cleanup report failed: $out"
  assert_contains "$out" "would remove $set_aside" "and the cleanup command names the same branch as removable"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$set_aside" >/dev/null ||
    fail "a read-only run removed the set-aside branch"

  out=$(run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed $set_aside" "the sweep removes it with --apply"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$set_aside" >/dev/null 2>&1 &&
    fail "the set-aside branch whose patches the base holds survived the sweep"
}
case_worktree_aSetAsideBranchThatCarriesWorkIsNamedNotRemoved() {
  # files: tools/loop/lib.sh tools/loop/worktree.sh tools/loop/loop-clean.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p set_aside out
  p=$(new_project)
  init_state "$p" 1 90
  git -C "$p" switch -c fix/issue-22-work >/dev/null 2>&1 || fail "could not create the attempt's branch"
  printf 'the blocked attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the blocked attempt (#22)" >/dev/null 2>&1 || fail "could not commit the attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  set_aside="loop/leftover/issue-22-work-20260101T000000Z"
  git -C "$p" branch "$set_aside" fix/issue-22-work >/dev/null 2>&1 || fail "could not set the attempt aside"
  git -C "$p" branch -D fix/issue-22-work >/dev/null 2>&1 || fail "could not drop the attempt's own branch"

  out=$(run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "kept $set_aside — carries work the base does not have" \
    "the sweep keeps a set-aside branch that carries work, and names why"
  out=$(run_clean "$p" --apply 2>&1) || fail "the cleanup failed: $out"
  assert_contains "$out" "kept $set_aside" "the cleanup command names it too"
  git -C "$p" rev-parse --verify --quiet "refs/heads/$set_aside" >/dev/null ||
    fail "a set-aside branch carrying unreviewed work was removed"
}
case_worktree_doesNotAdoptAChangeCreditedToAnotherIssue() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out status branch
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-23-a-blocked-attempt"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the blocked attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-foreign/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-foreign/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-foreign/evidence/TEST-foreign.xml"
  printf 'another item\n' > "$p/foreign.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: another item's change (#99)" >/dev/null 2>&1 ||
    fail "could not commit the foreign change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" adopt-item 23 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a change credited to another issue does not make the branch adoptable"
  assert_contains "$out" "adds no single archived change of its own" "the refusal names what the branch lacks"
  assert_not_contains "$out" "fix-foreign" "and it names no change the branch did not add"
  [ ! -f "$p/foreign.txt" ] || fail "another item's change was merged onto the base"
}
case_worktree_aShellSuiteLogIsAVerificationRecord() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p green red out state
  p=$(new_project)
  init_state "$p" 1 90
  green="fix/issue-24-the-shell-suites-green-log"
  red="fix/issue-25-a-red-shell-log"
  git -C "$p" switch -c "$green" >/dev/null 2>&1 || fail "could not create the finished attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/proposal.md"
  printf 'PASS gate#aStoppedStepIsNamedBeforeItsBound\nPASS gate#aStepOverItsBoundIsNamed\nPASS worktree#aShellSuiteLogIsAVerificationRecord\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/evidence/green-case.log"
  # The change's own red proof sits beside its green log, so the state can be read for naming what it accepted
  # (issue #1036: it printed the directory's whole list, red proofs beside the green one).
  printf 'FAIL worktree#theCaseThatStillFails\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-shell-suite-log/evidence/red-proof.log"
  printf 'the shell suite change\n' > "$p/shell-suite-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the shell suites' change (#24)" >/dev/null 2>&1 ||
    fail "could not commit the shell suite change"
  git -C "$p" switch -c "$red" main >/dev/null 2>&1 || fail "could not create the red attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-02-fix-a-red-suite-log/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-02-fix-a-red-suite-log/proposal.md"
  printf 'FAIL gate#theCaseThatStillFails\n' \
    > "$p/openspec/changes/archive/2026-01-02-fix-a-red-suite-log/evidence/red-on-HEAD.log"
  printf 'the red change\n' > "$p/red-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: a red suite log (#25)" >/dev/null 2>&1 || fail "could not commit the red change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" branch-state 24 "$green" 2>&1)
  state=$(printf '%s\n' "$out" | cut -f1)
  assert_eq "adoptable" "$state" "a branch whose green proof is the suite's own PASS log is adoptable: $out"
  assert_contains "$out" "green-case.log" "and the state names the log it read as the verification"
  assert_eq "green-case.log" "$(printf '%s\n' "$out" | cut -f3)" \
    "and it names the record it accepted alone, not the red proof beside it"

  # A log that names a failing case is the red proof and not a verification — the refusal a red-only XML earns
  # stays exactly where it was.
  assert_eq "archived-not-green" "$(run_worktree "$p" branch-state 25 "$red" 2>/dev/null | cut -f1)" \
    "a log carrying a failing case's line is not a verification record"

  out=$(run_worktree "$p" adopt-item 24 "$green" 2>&1) || fail "the adoption of the shell-suite branch failed: $out"
  assert_contains "$out" "· evidence green-case.log" "the adoption names the record it accepted alone: $out"
  [ -f "$p/shell-suite-fix.txt" ] || fail "the adopted change never landed on the base"
  return 0
}
case_worktree_anInterruptedCommitIsNamedAsTheRunsOwn() {
  # files: tools/loop/worktree.sh tools/loop/prescreen.sh tools/loop/state.sh tools/tooling.json
  # Two branches that carry commits and no archived change are two different facts (issue #1346): one is a child
  # that wrote nothing, the other a child that wrote everything and was ended at the clock. The commit says which,
  # and the state names it — without changing the standing of either, because work is work.
  local p branch out
  p=$(new_project)
  init_state "$p" 1 90
  # The one the run made when the clock ended the child.
  git -C "$p" switch -c fix/issue-21-a-demo main >/dev/null 2>&1 || fail "could not cut the interrupted branch"
  printf 'the change\n' > "$p/demo-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@example.invalid commit -qm "wip: a demo (#21) — the run ended the child before it answered" \
    -m "Loop-Interrupted: the item clock ended the child" >/dev/null 2>&1 || fail "could not make the interrupted commit"
  # The one a child left with no answer and no trailer: the same shape, a different fact.
  git -C "$p" switch -c fix/issue-22-other-demo main >/dev/null 2>&1 || fail "could not cut the blocked branch"
  printf 'other\n' > "$p/other-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@example.invalid commit -qm "wip: a blocked attempt (#22)" >/dev/null 2>&1 \
    || fail "could not make the blocked commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" branch-state 21 fix/issue-21-a-demo 2>&1)
  assert_eq "interrupted" "$(printf '%s\n' "$out" | cut -f1)" \
    "a tip carrying the trailer is named for what it is: $out"
  assert_eq "unfinished" "$(run_worktree "$p" branch-state 22 fix/issue-22-other-demo 2>/dev/null | cut -f1)" \
    "a branch with commits and no trailer keeps the word it had"

  # The screen reads it as work, which is the whole point of not giving it a new standing: an item whose tree holds
  # the change is resumed, not refused.
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_prescreen "$p" --json 2>&1) || fail "the pre-screen failed: $out"
  assert_eq "eligible" "$(printf '%s' "$out" | jq -r '.[] | select(.issue == 21) | .verdict')" \
    "an interrupted item is work, exactly as an unfinished one is"
}

case_worktree_aSingleCasesLogIsNotTheChangesGate() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p branch out status
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-26-a-single-cases-log"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the finished attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/proposal.md"
  printf 'PASS policy#aRangeReadOfATrackedFileIsRefusedAndALogIsNot\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence/green-policy-case.log"
  printf 'FAIL policy#theTrackedReadIsRefused\nFAIL policy#aLogIsRead\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence/gate-red-policy-case.log"
  printf 'FAIL policy#theTrackedReadIsRefused\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-a-single-cases-log/evidence/red-on-HEAD.log"
  printf 'the single-case change\n' > "$p/single-case-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: a single case's log (#26)" >/dev/null 2>&1 || fail "could not commit the change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" branch-state 26 "$branch" 2>&1)
  assert_eq "archived-not-green" "$(printf '%s\n' "$out" | cut -f1)" \
    "one case's own log is not the change's verification: $out"
  assert_eq "" "$(printf '%s\n' "$out" | cut -f3)" "and the state names no record as the verification"

  out=$(run_worktree "$p" adopt-item 26 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "the branch is not adopted on one case's log: $out"
  [ ! -f "$p/single-case-fix.txt" ] || fail "the branch was merged on one case's log"
}
case_worktree_theGatesTallyTravelsWithTheChangeItMeasured() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p w tally out gated blocked answered
  p=$(new_project); w="$p/.pi/worktrees/loop"; tally="$w/app/build/test-results/loop-gate"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  gated="openspec/changes/archive/2026-01-01-fix-the-gate-tally-travels"
  blocked="openspec/changes/archive/2026-01-02-fix-the-gate-that-did-not-pass"
  answered="openspec/changes/archive/2026-01-03-fix-a-change-that-answers-for-its-own-gate"
  red='<testsuite name="red-on-HEAD" tests="3" failures="1" errors="0"></testsuite>'

  # The item the gate measured and passed, whose worker copied nothing: the tally sits in the build output that git
  # ignores and that the next item's start clears, so the change's evidence held the red record and no green one.
  run_worktree "$p" start-item 21 the-gate-tally-travels >/dev/null || fail "the first item did not start"
  mkdir -p "$w/$gated/evidence" "$tally"
  printf 'archived\n' > "$w/$gated/proposal.md"
  printf '%s\n' "$red" > "$w/$gated/evidence/red-on-HEAD.xml"
  printf '<testsuite name="loop-selftest" tests="543" failures="0" errors="0"></testsuite>\n' \
    > "$tally/demo_suite.sh.xml"
  printf 'LOOP-GATE-STEP: the-demo-suite — green\nLOOP-GATE: tests=543 failures=0 errors=0 (/)\n' \
    > "$tally/gate.log"
  printf 'the fix\n' > "$w/gate-tally-fix.txt"
  out=$(run_worktree "$p" end-item 21 the-gate-tally-travels 2>&1) || fail "end-item of the gated item failed: $out"
  [ -f "$w/$gated/evidence/demo_suite.sh.xml" ] ||
    fail "the gate's tally did not travel with the change it measured: $(ls "$w/$gated/evidence")"
  [ -f "$w/$gated/evidence/gate.log" ] || fail "the gate's own log did not travel with the change"
  [ -f "$w/$gated/evidence/red-on-HEAD.xml" ] || fail "the red record the worker wrote was replaced"
  out=$(run_worktree "$p" branch-state 21 fix/issue-21-the-gate-tally-travels 2>&1)
  assert_eq "adoptable" "$(printf '%s\n' "$out" | cut -f1)" \
    "a change whose evidence carries the gate's own tally reads as verified: $out"
  assert_contains "$out" "demo_suite.sh.xml" "and the state names the tally it read"

  # A gate that did not pass carries its verdict, and nothing else (issue #1035): the run that ended on it is why this
  # branch must not be adopted, so the tally travels as `gate-red.log` — the verdict alone, never a step's log or XML,
  # which `verification_record_green` would read as a measurement the blocked run never took.
  run_worktree "$p" start-item 22 the-gate-that-did-not-pass >/dev/null || fail "the second item did not start"
  mkdir -p "$w/$blocked/evidence"
  printf 'archived\n' > "$w/$blocked/proposal.md"
  printf '%s\n' "$red" > "$w/$blocked/evidence/red-on-HEAD.xml"
  printf '<testsuite name="loop-selftest" tests="543" failures="1" errors="0"></testsuite>\n' \
    > "$tally/demo_suite.sh.xml"
  printf 'LOOP-GATE-STEP: demo_suite — red\nLOOP-GATE: tests=543 failures=1 errors=0 (/)\n' > "$tally/gate.log"
  out=$(run_worktree "$p" end-item 22 the-gate-that-did-not-pass 2>&1) || fail "end-item of the blocked item failed: $out"
  [ -f "$w/$blocked/evidence/gate-red.log" ] ||
    fail "the red tally did not travel with the change it blocked: $(ls "$w/$blocked/evidence")"
  assert_contains "$(< "$w/$blocked/evidence/gate-red.log")" 'LOOP-GATE: tests=543 failures=1 errors=0' \
    "the record carries the gate's own tally line"
  assert_not_contains "$(< "$w/$blocked/evidence/gate-red.log")" 'PASS ' \
    "and nothing it carries can read as a verification"
  [ ! -e "$w/$blocked/evidence/demo_suite.sh.xml" ] ||
    fail "a step's XML travelled with the red gate: $(ls "$w/$blocked/evidence")"
  out=$(run_worktree "$p" branch-state 22 fix/issue-22-the-gate-that-did-not-pass 2>&1)
  assert_eq "gate-red" "$(printf '%s\n' "$out" | cut -f1)" \
    "a branch whose gate did not pass states that, not that it is unverified: $out"
  assert_contains "$out" "gate-red.log" "and the state names the record it read"

  # A change that already answers for its own gate is left exactly as it stands: the convention every worker followed
  # before this was enforced does not become two copies of one tally.
  run_worktree "$p" start-item 23 a-change-that-answers-for-its-own-gate >/dev/null || fail "the third item did not start"
  mkdir -p "$w/$answered/evidence"
  printf 'archived\n' > "$w/$answered/proposal.md"
  printf '<testsuite name="the-cases-own" tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$w/$answered/evidence/TEST-the-cases-own.xml"
  printf 'LOOP-GATE: tests=543 failures=0 errors=0 (/)\n' > "$tally/gate.log"
  out=$(run_worktree "$p" end-item 23 a-change-that-answers-for-its-own-gate 2>&1) ||
    fail "end-item of the answered item failed: $out"
  [ ! -e "$w/$answered/evidence/demo_suite.sh.xml" ] ||
    fail "a change that answers for its own gate had the gate's tally written beside it"
  [ -f "$w/$answered/evidence/TEST-the-cases-own.xml" ] || fail "the change's own record was removed"
  return 0
}
case_worktree_aBranchWhoseRunEndedBlockedIsNotAdoptable() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p w tally change out status
  p=$(new_project); w="$p/.pi/worktrees/loop"; tally="$w/app/build/test-results/loop-gate"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  change="openspec/changes/archive/2026-01-05-fix-a-blocked-item"
  run_worktree "$p" start-item 31 a-blocked-item >/dev/null || fail "the blocked item did not start"
  mkdir -p "$w/$change/evidence" "$tally"
  printf 'archived\n' > "$w/$change/proposal.md"
  printf 'PASS worktree#theCaseTheWorkerRan\n' > "$w/$change/evidence/green-one-case.log"
  printf 'LOOP-GATE-STEP: loop-selftest.sh — red\nLOOP-GATE: tests=1261 failures=1 errors=0 (/)\n' > "$tally/gate.log"
  printf 'the fix\n' > "$w/blocked-fix.txt"
  out=$(run_worktree "$p" end-item 31 a-blocked-item 2>&1) || fail "end-item of the blocked item failed: $out"
  out=$(run_worktree "$p" branch-state 31 fix/issue-31-a-blocked-item 2>&1)
  assert_eq "gate-red" "$(printf '%s\n' "$out" | cut -f1)" \
    "the branch whose run ended on a red gate states that, not adoptable: $out"
  assert_contains "$out" "gate-red.log" "and the state names the record it read"
  [ -f "$w/$change/evidence/gate-red.log" ] ||
    fail "the blocked run's verdict did not travel with its change: $(ls "$w/$change/evidence")"
  out=$(run_worktree "$p" adopt-item 31 fix/issue-31-a-blocked-item 2>&1); status=$?
  assert_eq "5" "$status" "a branch whose run ended on a red gate is not adopted"
  assert_contains "$out" "ended on a red gate" \
    "the refusal names the red gate rather than a missing verification"
  [ ! -f "$p/blocked-fix.txt" ] || fail "the blocked attempt's change was merged onto the base"
  return 0
}
case_worktree_refusesWhenMainAdvanced() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 2 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the first item did not start"

  git -C "$p" commit --allow-empty -qm "a change landed on main while the run was open"
  tip=$(git -C "$p" rev-parse --short main)
  out=$(run_worktree "$p" start-item 22 other 2>&1); status=$?
  assert_eq "5" "$status" "a stale base refuses the next item"
  assert_contains "$out" "base moved" "the refusal names the condition"
  assert_contains "$out" "${base:0:12}" "it names the run's base commit"
  assert_contains "$out" "$tip" "it names the commit main has advanced to"
  return 0
}
case_worktree_keepsByDefaultAndRemovesOnRequest() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  [ -d "$p/.pi/worktrees/loop" ] || fail "the worktree was removed although nothing asked for it"
  run_one_item "$p" "$d" --clean-worktree >/dev/null || fail "the second run failed"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "the worktree survived --clean-worktree"
  # The check is the worktree git lists, not the substring: the loop runs its own suite from
  # `.pi/worktrees/loop`, so every scratch project's path contains `worktrees/loop` and the old match failed on
  # the run's own root rather than on a leftover entry (measured 2026-10-21, issue #229 — reproduced on HEAD at
  # a copy whose path held that segment, green at one whose path did not).
  if git -C "$p" worktree list --porcelain | grep -qxF "worktree $p/.pi/worktrees/loop"; then
    fail "git still lists the worktree that was removed"
  fi
  return 0
}
case_worktree_keepsSourcesNotBuildOutput() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p w outside out bytes branch
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  outside="$d/outside"; mkdir -p "$outside"
  printf 'the file outside the tree\n' > "$outside/keep.txt"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # The child builds: one recorded build directory with real bytes, and one recorded path that is a symlink
  # out of the tree. Both are gitignored, so the run's own `git add -A` does not stage them either.
  cat > "$d/worker-action.sh" <<ACTION
case "\$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence app/build/test-results/loop-gate
    printf 'archived\\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf '<testsuite tests="1" failures="0"></testsuite>\\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf '<testsuite tests="1" failures="0"></testsuite>\\n' > app/build/test-results/loop-gate/TEST-demo.xml
    head -c 102400 /dev/zero > app/build/blobs.bin
    mkdir -p core
    ln -s "$outside" core/build
    printf 'the fix\\n' > demo-fix.txt
    ;;
esac
ACTION

  out=$(run_loop "$p" --items 1 --minutes 90 2>&1) || fail "the run failed: $out"
  [ -d "$w" ] || fail "the worktree was not kept"
  [ ! -e "$w/app/build" ] || fail "the kept worktree still carries its build output: $(du -sh "$w/app/build" | cut -f1)"
  [ -f "$w/demo-fix.txt" ] || fail "the kept worktree lost the change's source file"
  [ -L "$w/core/build" ] || fail "a recorded path that is a symlink was removed from the kept worktree"
  [ -f "$outside/keep.txt" ] || fail "the removal followed the symlink out of the worktree"
  assert_eq "" "$(git -C "$w" status --porcelain)" "the kept worktree is clean, its git state untouched"
  branch=$(cat "$w/.pi/loop-branch")
  # The branch the run committed on is gone once the run merged it — the work is in the base — and the kept
  # worktree still holds the commit it carried.
  [ -z "$(git -C "$p" branch --list "$branch")" ] || fail "the run's branch $branch is still there"
  # The commit the worktree holds is the item's own — the branch the run committed on, released after the landing —
  # while the base carries what the forge made of it (issue #1351): a squash is a different object, so the two are read
  # for what each is, and the change itself is on both.
  # The kept worktree holds commits the base does not (issue #1351): the item's own, which the landing's release left
  # the tree on. A squash makes the base's copy a different object, so identity is read as "not in the base".
  [ "$(git -C "$p" rev-list --count "main..$(git -C "$w" rev-parse HEAD)" 2>/dev/null || echo 0)" -ge 1 ] ||
    fail "the kept worktree holds nothing the base does not: $(git -C "$w" log -1 --format=%s)"
  assert_contains "$(git -C "$p" ls-tree -r --name-only main)" 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' \
    "and the base carries the change that commit made"
  bytes=$(printf '%s\n' "$out" | sed -n 's/.*removed from the kept worktree: \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$bytes" ] || fail "the run does not say how much build output it removed: $out"
  [ "$bytes" -ge 102400 ] || fail "the run reports $bytes B removed, fewer than the 102400 B the child built"
}
case_worktree_aDiffIsPublishedAsAPullRequestWhenAsked() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/close-arm.sh tools/loop/loop.conf tools/loop/lib.sh tools/loop/phases.tsv tools/loop/events.tsv tools/loop/tests/fixtures/scenarios/one/ tools/issues/tests/fixtures/gh tools/tooling.json tools/pi-child-events.sh
  local d p origin out record branch before
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base where a person left it"
  # The forge will not merge this request, and the marker is the case's own file: the run's landing is the forge's.
  export GH_STUB_MARKS="$d"
  # One ask: this case stages a forge that will not merge, and the arm's own wait (issue #1353) would spend the key's
  # seconds retrying a refusal the case wants read now.
  export LOOP_PR_MERGE_WAIT_SECONDS=0
  : > "$d/forge-will-not-merge"
  before=$(git -C "$p" rev-parse main)
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes --open-pr yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  # A forge that will not merge leaves the item unlanded, and since #1351 there is no other road: the item is
  # blocked, its branch is kept, and what the request was opened on is still recorded.
  assert_eq "blocked" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "a request the forge will not merge is an item that does not close"
  assert_eq "$before" "$(git -C "$p" rev-parse main)" "and the base did not move"
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-*' | head -1)
  [ -n "$branch" ] || fail "the item kept no branch to land later"
  assert_contains "$(cat "$GH_STUB_RECORD")" "pr create --head $branch --base main" \
    "the run asks the forge for a pull request on the branch it committed, onto the base it lands"
  record="$(dirname "$(state_file "$p")")/run-events.jsonl"
  [ -f "$record" ] || fail "the run wrote no record at $record"
  assert_eq "41" "$(jq -r 'select(.kind == "pr-opened") | .number | tostring' "$record" | head -1)" \
    "the record carries the number the forge answered"
  assert_eq "passing" "$(jq -r 'select(.kind == "pr-opened") | .checks' "$record" | head -1)" \
    "the record carries the checks state the forge reported"
  assert_eq "MERGEABLE" "$(jq -r 'select(.kind == "pr-opened") | .mergeable' "$record" | head -1)" \
    "the record carries the mergeable state the forge reported"
  assert_eq "1" "$(jq -r 'select(.kind == "pr-opened") | .open | tostring' "$record" | head -1)" \
    "the record carries a counted open pull-request total beside the other two readings"
  # The forge will not merge it, and since #1351 that is the item's landing: the refusal is recorded with the number
  # the request was opened on, no landing is claimed, and the item keeps its branch (issues #1349, #1351).
  assert_eq "merge-refused" "$(jq -r 'select(.kind == "forge-merge-refused") | .why' "$record" | head -1)" \
    "a forge that will not merge the request is recorded as a refusal"
  assert_eq "41" "$(jq -r 'select(.kind == "forge-merge-refused") | .number | tostring' "$record" | head -1)" \
    "with the number the request was opened on"
  assert_eq "" "$(jq -r 'select(.kind == "pr-merged") | .landing' "$record" | head -1)" \
    "and claims no landing the forge did not make"
  assert_eq "null" "$(jq -r '.items[0].merged.sha // "null"' "$(state_file "$p")")" \
    "and the record claims no landing"
}

case_worktree_anUnreachableForgeCostsTheItemNothing() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/lib.sh tools/loop/events.tsv tools/issues/tests/fixtures/gh tools/tooling.json tools/pi-child-events.sh
  local d p origin out record before branch
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  before=$(git -C "$p" rev-parse main)
  export GH_STUB_FAIL='pr create'
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes --open-pr yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  unset GH_STUB_FAIL
  # Since the forge is the only road into the base (issue #1351), a forge the run cannot reach withholds the closure:
  # there is no second road to fall back on. What it does not cost is the work — the branch and the commits the item
  # made are still there for the next run to land — and the record says what the forge refused.
  assert_eq "blocked" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "a forge the run cannot reach withholds the closure, because there is no other road into the base"
  assert_eq "unmergeable" "$(jq -r '.items[0].stopReason // empty' "$(state_file "$p")")" \
    "and the item is classified by the landing it could not take"
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-*' | head -1)
  [ -n "$branch" ] || fail "the item's branch is gone with the closure it did not get"
  assert_contains "$(git -C "$p" ls-tree -r --name-only "$branch")" 'demo-fix.txt' \
    "the work the item did is still on its branch, for the next run to land"
  assert_eq "$before" "$(git -C "$p" rev-parse main)" "and the base did not move: nothing landed"
  record="$(dirname "$(state_file "$p")")/run-events.jsonl"
  assert_eq "create-refused" "$(jq -r 'select(.kind == "pr-unreachable") | .why' "$record" | head -1)" \
    "the record names what the forge refused"
  assert_eq "" "$(jq -r 'select(.kind == "pr-opened") | .issue' "$record")" \
    "and claims no pull request the run did not open"
}

case_worktree_noPushWithoutTheFlag() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p trace hits
  # The engine's scripts, not this suite's own test code: the suite lives under `tools/loop/tests/` and names
  # every word it looks for here, so the directory is excluded rather than the word.
  # The absence this case used to hold became a guard when the loop learned to open one (issue #1174): the write
  # exists, in one function of one file, and the only caller of that function is the step `--open-pr yes` reaches.
  # A run asked to publish and nothing more therefore still opens no change request, and the count of the call is
  # what says so — a second site, in any file, is red here rather than in a person's review.
  hits=$(grep -rln 'gh pr create' "$LOOP_PROJECT_ROOT/tools/loop/" --exclude-dir=tests || true)
  assert_contains "$hits" 'tools/loop/leftovers.sh' "the change request is written where the push lives"
  assert_eq "1" "$(printf '%s\n' "$hits" | grep -c .)" "one file of the engine asks the forge for a change request: $hits"
  assert_eq "1" "$(grep -c 'gh pr create' "$LOOP_ENGINE/leftovers.sh")" "and one call of it"
  assert_eq "1" "$(grep -c '^open_pull_request()' "$LOOP_ENGINE/leftovers.sh")" "behind one named step"
  assert_contains "$(grep -B4 'open_pull_request "' "$LOOP_ENGINE/run.sh")" 'open_pr" = yes' \
    "and a call site only the flag reaches"
  assert_eq "1" "$(grep -c 'push_branch()' "$LOOP_ENGINE/leftovers.sh")" "the push is one named call"
  assert_eq "1" "$(grep -c 'push_branch "' "$LOOP_ENGINE/run.sh")" \
    "and one call site: the loop over the ref a run asked to publish leaves (issue #1027)"
  # The call is inside the flag's block, not merely two lines under it: the base the loop hands it is dropped when the
  # forge has already landed that base (issue #1349), so a guard line stands between the `if` and the call.
  assert_contains "$(awk '/^  if \[ "\$push" = yes \]; then/,/^  fi/' "$LOOP_ENGINE/run.sh")" 'push_branch "' \
    "the call site is guarded by the flag"
  assert_contains "$(grep 'for publish_ref in ' "$LOOP_ENGINE/run.sh")" 'fix/issue-$issue-$slug' \
    "the item's branch is the one ref it publishes"
  # The base is not one of them (issue #1351): it moves when the forge merges the request, and a push of it would be
  # a second landing of the same work — one the required check never saw.
  assert_not_contains "$(grep 'for publish_ref in ' "$LOOP_ENGINE/run.sh")" 'loop_base_ref' \
    "and no base: it moves when the forge merges the request"

  # The flag is what pushes, and since #1351 a request is what the flag is for: the run publishes the head because
  # the forge merges on the remote, so a run asked for neither a request nor a publish writes nothing there. git's
  # own trace is the log (git is never stubbed — D13).
  d=$(scratch); p=$(new_project)
  trace="$d/git.trace"
  export GIT_TRACE="$trace"
  run_one_item "$p" "$d" --open-pr no >/dev/null || fail "the run failed"
  [ -s "$trace" ] || fail "git was not traced, so the case would prove nothing"
  assert_eq "0" "$(grep -c 'git push' "$trace" || true)" \
    "a run that was asked for neither a request nor a publish does not push"
}
case_worktree_pushSkipsABranchItAlreadyMerged() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out branch
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  # A remote that answers: without one, a push of a branch that *does* exist would fail as well, and the case
  # could not tell the skip from a remote that is not there.
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the reviewed item is closed"
  branch=$(jq -r '.items[0].merged.branch' "$(state_file "$p")")
  assert_contains "$(cat "$out")" "nothing to publish for $branch" \
    "a branch the run merged and released is a named skip, not git's refspec error"
  assert_not_contains "$(cat "$out")" "does not match any" "the run never hands git a refspec it deleted"
  assert_eq "" "$(git -C "$origin" for-each-ref "refs/heads/$branch")" \
    "the remote carries no branch of a closed item"
}
case_worktree_publishesTheBaseItLandedOn() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out before landed d2 p2 origin2 out2
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not stand the remote's base where a person left it"
  before=$(git -C "$origin" rev-parse refs/heads/main)
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  landed=$(git -C "$p" rev-parse main)
  [ "$landed" != "$before" ] || fail "the run landed nothing, so the case would prove nothing: $(cat "$out")"
  assert_eq "$landed" "$(git -C "$origin" rev-parse refs/heads/main)" \
    "a run asked to publish leaves the remote's base carrying its last landing, not where a person left it"

  # A base publish that does not succeed is one line naming the base and where its commits stayed, and it is not
  # retried: the arm is the same function's `publish-failed`, reached with a remote whose own hook refuses the push.
  d2=$(scratch); p2=$(new_project); origin2="$d2/origin.git"
  git init -q --bare "$origin2" >/dev/null 2>&1 || fail "could not create the refusing remote"
  printf '#!/bin/sh\nexit 1\n' > "$origin2/hooks/pre-receive" || fail "could not write the refusing hook"
  chmod +x "$origin2/hooks/pre-receive" || fail "could not make the hook executable"
  set_origin "$p2" "$origin2" || fail "could not add the refusing remote"
  out2="$d2/run.txt"
  run_one_item "$p2" "$d2" --review on --push yes >"$out2" 2>&1 || fail "the second run itself failed: $(cat "$out2")"
  assert_contains "$(cat "$out2")" "the push of fix/issue-" \
    "a head publish that fails names the branch it could not publish"
  assert_contains "$(cat "$out2")" "its commits stay in the run tree, not on the remote" \
    "and says where the commits stayed"
  assert_eq "1" "$(grep -c 'the push of fix/issue-' "$out2")" "the failed publish is not retried"
  # …and the base is not one of the refs that could fail, because it is not published at all (#1351): it reaches the
  # remote when the forge merges the request, which is the landing the required check answers for.
  assert_not_contains "$(cat "$out2")" "the push of main failed" \
    "the base does not travel: a push of it would be the second landing the forge's merge rules out"
}
case_worktree_theBranchIsRebasedOntoTheBaseBeforeItIsPublished() {
  # files: tools/loop/worktree.sh tools/loop/leftovers.sh tools/loop/events.tsv tools/loop/layout.tsv
  # The order the change request owes (issue #1177): a rebase rewrites the commits a gate read, so the base is taken
  # first and the head published second — CI then validates the tree the base receives. The verb owns the git; the
  # three states it answers in are what the run records.
  local d p w branch out
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  branch=fix/issue-24-demo
  # The worktree the verb rebases in is the one `create` stands, and `LOOP_WORKTREE` is what names it (`$w`).
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "the worktree could not be created"
  git -C "$w" checkout -q -b "$branch" >/dev/null 2>&1 || fail "the item's branch could not be made"
  printf 'the change\n' > "$w/demo.txt"
  git -C "$w" add demo.txt >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -q -m 'the change' >/dev/null 2>&1     || fail "the item's commit could not be made"
  # The base moves under the branch: this is the state every second item starts in, and the one the gate would read
  # as the item's own tree if the rebase came after it.
  printf 'the base moved\n' > "$p/base.txt"
  git -C "$p" add base.txt >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the base moved' >/dev/null 2>&1

  out=$(run_worktree "$p" rebase-onto 24 "$branch" main 2>&1)
  assert_eq "0" "$?" "a branch behind the base is rebased rather than refused: $out"
  assert_eq "rebased $branch 1 1" "$out" "the verb names the branch, what it was behind and what it carries"
  git -C "$w" merge-base --is-ancestor main "$branch" || fail "the branch does not carry the base it was rebased onto"
  assert_eq "0" "$(git -C "$w" rev-list --count "$branch..main")" "nothing is left behind the base"
  assert_eq "" "$(git -C "$w" status --porcelain)" "the worktree the rebase ran in is clean"

  # A branch already on the base is a skip, not a second rebase: the run says which of the two it did.
  out=$(run_worktree "$p" rebase-onto 24 "$branch" main 2>&1)
  assert_eq "current $branch 0 1" "$out" "a branch that already carries the base is left alone"
  # A branch this tree no longer has is nothing to rebase — the release deletes it after the landing.
  out=$(run_worktree "$p" rebase-onto 24 fix/issue-24-gone main 2>&1)
  assert_eq "absent fix/issue-24-gone" "$out" "an absent branch is a skip and not a failure"

  # A branch that cannot take the base: the conflicting path is named, the branch is left exactly as it stood, and
  # the caller is told by the exit status rather than by a half-applied rebase.
  branch2=fix/issue-25-demo
  git -C "$w" checkout -q -b "$branch2" main~1 >/dev/null 2>&1 || fail "the second branch could not be made"
  printf 'one\n' > "$w/shared.txt"
  git -C "$w" add shared.txt >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -q -m 'the branch half' >/dev/null 2>&1
  printf 'two\n' > "$p/shared.txt"
  git -C "$p" add shared.txt >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the base half' >/dev/null 2>&1
  head_before=$(git -C "$w" rev-parse "$branch2")
  out=$(run_worktree "$p" rebase-onto 25 "$branch2" main 2>&1); status=$?
  assert_eq "1" "$status" "a branch that cannot be rebased is reported and not raised: $out"
  assert_contains "$out" "conflict $branch2 main" "the verb names the branch and the base it could not take"
  assert_contains "$out" "shared.txt" "and the path git could not take, which is the record a person needs"
  assert_eq "$head_before" "$(git -C "$w" rev-parse "$branch2")" \
    "the branch was left exactly as it stood rather than half-rebased"
  assert_eq "" "$(git -C "$w" status --porcelain)" "and the worktree is not left mid-rebase"
  # …but a conflict in the engine's **own declaration** is an append on each side, and that has a written rule (issue
  # #1896): the rows are unioned by name and the reader sets merged. Measured 2027-01-01 — `#1882`, `#1893` and `#1896`
  # each stood red for hours on exactly this file, which the resolver then refused as 'no rule'.
  local branch3 head3
  branch3="fix/issue-26-two-rows-appended"
  # The declaration the engine ships is not in the fixture project, so the case writes one: two tracked files that both
  # sides append a row to is the shape the rule exists for, and the resolver reads the three index stages either way.
  mkdir -p "$p/tools/loop"
  printf '# the shared declaration\nbase_row\tlib.sh\trun.sh\n' > "$p/tools/loop/shared.tsv"
  git -C "$p" add tools/loop/shared.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the shared declaration' >/dev/null 2>&1
  git -C "$w" checkout -q -b "$branch3" main >/dev/null 2>&1 || fail "the third branch could not be made"
  printf 'probe_one\tlib.sh\trun.sh\n' >> "$w/tools/loop/shared.tsv"
  git -C "$w" add tools/loop/shared.tsv >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -q -m 'one row appended' >/dev/null 2>&1
  printf 'probe_two\tlib.sh\tchild.sh\n' >> "$p/tools/loop/shared.tsv"
  git -C "$p" add tools/loop/shared.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'another row appended' >/dev/null 2>&1
  head3=$(git -C "$w" rev-parse "$branch3")
  out=$(run_worktree "$p" rebase-onto 26 "$branch3" main 2>&1); status=$?
  assert_eq "0" "$status" "two appended rows are not a conflict of intent: $out"
  [ "$(git -C "$w" rev-parse "$branch3")" != "$head3" ] || fail "the branch was not rebased onto the base"
  grep -q '^probe_one' "$w/tools/loop/shared.tsv" || fail "the branch's own row was dropped by the resolution"
  grep -q '^probe_two' "$w/tools/loop/shared.tsv" || fail "the base's row was dropped by the resolution"
  # …and two sides naming **different assigners** for one name is the one case the rule refuses, because no union is
  # right for it: it is a contradiction, not an append.
  local branch4 head4
  branch4="fix/issue-27-the-same-row-twice"
  git -C "$w" checkout -q -b "$branch4" main >/dev/null 2>&1 || fail "the fourth branch could not be made"
  printf 'probe_three\tlib.sh\trun.sh\n' >> "$w/tools/loop/shared.tsv"
  git -C "$w" add tools/loop/shared.tsv >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -q -m 'the row, one assigner' >/dev/null 2>&1
  printf 'probe_three\tchild.sh\trun.sh\n' >> "$p/tools/loop/shared.tsv"
  git -C "$p" add tools/loop/shared.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the row, another assigner' >/dev/null 2>&1
  head4=$(git -C "$w" rev-parse "$branch4")
  out=$(run_worktree "$p" rebase-onto 27 "$branch4" main 2>&1); status=$?
  assert_eq "1" "$status" "two assigners for one name is refused rather than unioned: $out"
  assert_contains "$out" "shared.tsv" "and the refusal names the declaration it could not read"
  assert_eq "$head4" "$(git -C "$w" rev-parse "$branch4")" "the branch is left as it stood"
  # …and the layout table's own row is merged **per column** (issue #1907): a base that added an owner to a row is
  # not lost when the branch raised that same row's bound. Measured 2027-01-01 — the `#1893` branch lost
  # `retire_completed_containers` from a row's cell until it was appended by hand and the table re-generated.
  local branch5 head5 row
  branch5="fix/issue-28-the-layout-row-two-columns"
  printf '# the layout declaration\nlib.sh\t100\t-\t-\tlib_fn\t-\nclose-arm.sh\t50\t-\t-\tretire_old\t-\n' > "$p/tools/loop/layout.tsv"
  git -C "$p" add tools/loop/layout.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the layout declaration' >/dev/null 2>&1
  git -C "$w" checkout -q -b "$branch5" main >/dev/null 2>&1 || fail "the fifth branch could not be made"
  printf '# the layout declaration\nlib.sh\t100\t-\t-\tlib_fn\t-\nclose-arm.sh\t80\t-\t-\tretire_old\t-\n' > "$w/tools/loop/layout.tsv"
  git -C "$w" add tools/loop/layout.tsv >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -q -m 'the branch raised the bound' >/dev/null 2>&1
  printf '# the layout declaration\nlib.sh\t100\t-\t-\tlib_fn\t-\nclose-arm.sh\t50\t-\t-\tretire_old retire_completed_containers\t-\n' > "$p/tools/loop/layout.tsv"
  git -C "$p" add tools/loop/layout.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the base added an owner' >/dev/null 2>&1
  head5=$(git -C "$w" rev-parse "$branch5")
  out=$(run_worktree "$p" rebase-onto 28 "$branch5" main 2>&1); status=$?
  assert_eq "0" "$status" "two columns of one layout row are not a conflict of intent: $out"
  [ "$(git -C "$w" rev-parse "$branch5")" != "$head5" ] || fail "the branch was not rebased onto the base"
  row=$(git -C "$w" show "$branch5:tools/loop/layout.tsv" 2>/dev/null | awk -F'\t' '$1=="close-arm.sh"{print $2 "|" $5}')
  assert_eq "80|retire_completed_containers retire_old" "$row" \
    "the rebased row keeps the base's new owner beside the branch's raised bound, sorted and deduplicated"
  # …and a union that would hand one function to **two** files is refused rather than written: the driver case
  # refuses a double claim, so the resolution must not produce the table that would fail it (issue #1907).
  local branch6 head6
  branch6="fix/issue-29-a-name-in-two-rows"
  printf '# the layout declaration\naa.sh\t10\t-\t-\tshared_fn\t-\nbb.sh\t10\t-\t-\t-\t-\n' > "$p/tools/loop/layout.tsv"
  git -C "$p" add tools/loop/layout.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'aa.sh owns the shared function' >/dev/null 2>&1
  git -C "$w" checkout -q -b "$branch6" main >/dev/null 2>&1 || fail "the sixth branch could not be made"
  printf '# the layout declaration\naa.sh\t10\t-\t-\t-\t-\nbb.sh\t20\t-\t-\tshared_fn\t-\n' > "$w/tools/loop/layout.tsv"
  git -C "$w" add tools/loop/layout.tsv >/dev/null 2>&1
  git -C "$w" -c user.name=t -c user.email=t@t commit -q -m 'the branch moves the function' >/dev/null 2>&1
  printf '# the layout declaration\naa.sh\t15\t-\t-\tshared_fn\t-\nbb.sh\t10\t-\t-\t-\t-\n' > "$p/tools/loop/layout.tsv"
  git -C "$p" add tools/loop/layout.tsv >/dev/null 2>&1
  git -C "$p" -c user.name=t -c user.email=t@t commit -q -m 'the base raises a bound' >/dev/null 2>&1
  head6=$(git -C "$w" rev-parse "$branch6")
  out=$(run_worktree "$p" rebase-onto 29 "$branch6" main 2>&1); status=$?
  assert_eq "1" "$status" "a union that would hand one function to two files is refused: $out"
  assert_contains "$out" "layout.tsv" "and the refusal names the declaration it could not read"
  assert_eq "$head6" "$(git -C "$w" rev-parse "$branch6")" "the branch is left as it stood"
}
case_worktree_aRejectedPushIsRecordedOnTheItem() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/state.sh tools/loop/report.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out sf issue before branch
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  # A remote that refuses every push is the state the item was filed on: two refused pushes in a run that closed
  # normally, one of them the base itself.
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the refusing remote"
  printf '#!/bin/sh\nexit 1\n' > "$origin/hooks/pre-receive" || fail "could not write the refusing hook"
  chmod +x "$origin/hooks/pre-receive" || fail "could not make the hook executable"
  set_origin "$p" "$origin" || fail "could not add the refusing remote"
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  sf=$(state_file "$p")
  jq -c '{item: (.items[0] | {issue, verdict, stopReason, publishRefused}), run: .run.publishRefused}' "$sf" \
    > /home/tim/projects/NaviVeylin/.pi/scratch/state-probe.log 2>&1 || true
  branch=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/fix/issue-*' | head -1)
  [ -n "$branch" ] || fail "the item kept no branch for the refusal to name"
  # The head is the one ref a run publishes (issue #1351): the base reaches the remote through the forge's merge and
  # is never pushed, so the refusal a remote makes here is the item's own.
  assert_eq 1 "$(jq -r --arg b "$branch" '[.items[0].publishRefused[]? | select(.branch == $b)] | length' "$sf")" \
    "the head a refusal kept off the remote is recorded on the item"
  assert_eq "$(git -C "$p" rev-parse "$branch")" \
    "$(jq -r --arg b "$branch" '.items[0].publishRefused[] | select(.branch == $b) | .sha // ""' "$sf")" \
    "the record carries the local head the push tried to publish"
  assert_eq "" "$(jq -r --arg b "$branch" '.items[0].publishRefused[] | select(.branch == $b) | .remote // ""' "$sf")" \
    "and the remote names nothing instead, because it never carried the branch"
  assert_eq 0 "$(jq -r '[.run.publishRefused[]?] | length' "$sf")" \
    "and the run records no refused base, because the base is not published at all"
  assert_contains "$(run_report "$p")" "publish refused: 1 — " \
    "the report names the refused publish and counts it"

  # The item's own branch is not reachable this way: the run merges it, the release deletes it, and the push of a
  # branch that no longer exists is the skip the case above pins. The verb is what carries a refused item branch,
  # so the write is taken from a state that still carries the item.
  issue=$(jq -r '.items[0].issue' "$sf")
  before=$(jq -r '[.items[0].publishRefused[]?] | length' "$sf")
  run_state "$p" publish-refused "$issue" --branch "fix/issue-$issue-demo" --sha deadbeef --remote cafe1234 >/dev/null \
    || fail "the item's refusal could not be recorded"
  assert_eq "$((before + 1))" "$(jq -r '[.items[0].publishRefused[]?] | length' "$sf")" \
    "a refused publish lands on the item, beside the landing's sha"
  assert_contains "$(run_report "$p")" "fix/issue-$issue-demo (local deadbeef, remote cafe1234)" \
    "and the report names the branch the remote does not carry"
  assert_contains "$(run_report "$p")" "publish refused: 2 — " "the count names both refusals"
  run_state "$p" publish-refused "$issue" --branch "fix/issue-$issue-demo" --sha deadbeef >/dev/null \
    || fail "the second refusal of one branch was refused"
  assert_eq "$((before + 1))" "$(jq -r '[.items[0].publishRefused[]?] | length' "$sf")" \
    "a branch refused twice is one entry"
  run_state "$p" publish-refused 999999 --branch dead-beef >/dev/null 2>&1
  assert_eq 5 "$?" "a refusal for an item the record does not carry is refused rather than written nowhere"
}
case_worktree_aRepairedRefusalDoesNotKeepALandedBranch() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p branch out
  p=$(new_project)
  branch="fix/issue-21-a-repaired-refusal"
  git -C "$p" checkout -q -b "$branch" || fail "could not create the repaired attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-repaired/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/TEST-repaired.xml"
  printf 'The run announced review round 1 of this change before its reviewer started.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/review-round-1-requested.md"
  printf 'The reviewer refused this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/review-failed-round-1.md"
  printf 'The reviewer passed this change in review round 2.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-repaired/evidence/review-round-2-passed.md"
  printf 'the repaired work\n' > "$p/repaired-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm "review: fix-repaired round 2 passed (#21)" >/dev/null 2>&1 ||
    fail "could not commit the repaired round"
  git -C "$p" checkout -q main || fail "could not return to the base"
  # The work landed by hand, as a fresh commit: the branch is landed by what it changed, not by where it points.
  git -C "$p" merge -q --squash "$branch" >/dev/null 2>&1 || fail "could not land the repaired change"
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm "fix: the repaired work (#21)" >/dev/null 2>&1 || fail "could not commit the landing"
  # The landing is published, because a base the remote does not hold is a base the forge never merged onto (#1351).
  git -C "$p" push -q origin main >/dev/null 2>&1 || true
  # The run's recorded base is the base the sweep reads, so it is taken **after** the landing: the branch is landed
  # by what the base carries, and a base recorded before the landing would answer about a tree that never held it.
  init_state "$p" 1 90

  out=$(run_worktree "$p" prune-landed --apply 2>&1) || fail "the sweep failed: $out"
  assert_contains "$out" "removed $branch" \
    "a branch the base carries is swept, whatever it refused on the way to passing"
  assert_not_contains "$out" "kept $branch — the reviewer refused it" \
    "and a refusal the branch's last round did not repeat is not read as its verdict"
}
case_worktree_refusesABranchWhoseReviewFailed() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  # A branch that carries one archived change and a green verification is adoptable by every input the run
  # checked before #185 — and one the reviewer refused looks exactly the same from the outside. The verdict
  # therefore travels inside the change's own evidence directory, and adoption reads it there.
  local p w out status branch
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  branch="fix/issue-21-a-refused-change"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the refused attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-refused/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence/TEST-refused.xml"
  printf 'the refused change\n' > "$p/refused-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the refused change (#21)" >/dev/null 2>&1 ||
    fail "could not commit the refused change"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"

  # The reviewer refused round 2 of exactly this change. What the run writes on the branch is what a later
  # run reads (`run#recordsAFailedReviewOnTheBranch` covers the writing); here the file is placed on the
  # branch the way the run's own commit leaves it.
  git -C "$p" switch -q "$branch" >/dev/null 2>&1 || fail "could not switch to the attempt's branch"
  printf 'The reviewer refused this change in review round 2.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-refused/evidence/review-failed-round-2.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "review: refused in round 2" >/dev/null 2>&1 ||
    fail "could not commit the verdict"
  git -C "$p" switch -q main >/dev/null 2>&1 || fail "could not return to the base"

  out=$(run_worktree "$p" adopt-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a branch whose review was refused is not adopted"
  assert_contains "$out" "the reviewer refused" "the refusal says why"
  assert_contains "$out" "round 2" "and names the round the verdict came from"
  [ ! -f "$p/refused-fix.txt" ] || fail "the refused change was merged onto the base anyway"
}
case_worktree_refusesABranchWhoseReviewRoundNeverAnswered() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p out status branch state
  p=$(new_project)
  init_state "$p" 1 90
  branch="fix/issue-24-an-unanswered-round"
  git -C "$p" switch -c "$branch" >/dev/null 2>&1 || fail "could not create the unanswered attempt's branch"
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/proposal.md"
  printf '<testsuite tests="2" failures="0" errors="0"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence/TEST-unanswered.xml"
  # Round 1 answered, round 2 was announced and its reviewer never wrote a word: a previous answer does not
  # license the round after it, which is exactly the shape #249's branch had.
  printf 'The reviewer passed this change in review round 1.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence/review-round-1-passed.md"
  printf 'Review round 2 of this change was announced.\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-unanswered/evidence/review-round-2-requested.md"
  printf 'the change nobody graded\n' > "$p/unanswered-fix.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: the unanswered change (#24)" >/dev/null 2>&1 ||
    fail "could not commit the unanswered change"
  git -C "$p" switch -q main >/dev/null 2>&1 || fail "could not return to the base"

  state=$(run_worktree "$p" branch-state 24 "$branch" 2>&1 | cut -f1)
  assert_eq "review-unanswered" "$state" "the branch states that its last review round never answered"
  out=$(run_worktree "$p" adopt-item 24 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a branch whose last review round never answered is not adopted"
  assert_contains "$out" "never answered" "the refusal says why"
  assert_contains "$out" "round 2" "and names the round that stayed silent"
  [ ! -f "$p/unanswered-fix.txt" ] || fail "the unanswered change was merged onto the base anyway"
}
case_worktree_refusesToMergeOverADirtyProjectTree() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status branch tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")

  printf 'the work left behind\n' > "$p/stray.txt"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a project tree that is not clean refuses the merge"
  assert_contains "$out" "not clean" "the refusal says why"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached the base although the merge was refused"
  rm -f "$p/stray.txt"

  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1) || fail "the merge was refused on a clean tree: $out"
  assert_contains "$out" "merged: branch $branch" "the merge names the branch it landed"
  assert_contains "$out" "· commits " "and the commits it carried"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the branch, fast-forwarded"
}
case_worktree_theLandingDecidesByTheReadingItIsHanded() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status branch tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")
  printf 'the work left behind\n' > "$p/stray.txt"

  # A difference the run placed in its own child's tree decides the landing, as it decides every other reading.
  out=$(run_worktree "$p" merge-item 21 "$branch" --outside-write-decides yes \
    --outside-write-note "the project tree changed while this process ran: ?? stray.txt — attributed=4242" 2>&1); status=$?
  assert_eq "5" "$status" "a difference the run can place refuses the merge"
  assert_contains "$out" "not clean" "with the landing's own reason"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "and the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached the base although the merge was refused"

  # …and the same difference, placed in nothing of the run's own tree, is recorded and merged over: the item's work is
  # on the base, and the path nobody can place is named where a later reader looks for the readings.
  out=$(run_worktree "$p" merge-item 21 "$branch" --outside-write-decides no \
    --outside-write-note "the project tree changed while this process ran: ?? stray.txt — attributed=none" 2>&1); status=$?
  assert_eq "0" "$status" "a difference the run placed in nothing does not stop the landing"
  assert_contains "$out" "LOOP-OUTSIDE-WRITE: the landing merges over a difference no process of this run was tied to" \
    "the landing records the difference it merged over"
  assert_contains "$out" "stray.txt" "and the paths it read"
  assert_contains "$out" "merged: branch $branch" "then lands the branch it was handed"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the branch, fast-forwarded"
  assert_eq "?? stray.txt" "$(git -C "$p" status --porcelain -- stray.txt)" \
    "and the difference stays in the tree, in no commit of the merge"
}
case_worktree_theRefusalNamesThePathsTheRecordCarries() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w base out status branch
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  # The round takes its own difference back before it ends (issue #1098), so the tree this landing reads is clean of
  # it: the paths travel with the call, taken from the item's own record, and the refusal names them — one path a line,
  # which is the shape `run.sh` reads the recorded paths back out of (#883). A landing that read only the live tree
  # would merge over nothing here and the refusal a person acts on would name no path at all.
  out=$(run_worktree "$p" merge-item 21 "$branch" \
    --outside-write-recorded "uncommitted.txt left-behind.txt" 2>&1); status=$?
  assert_eq "5" "$status" "a landing handed a difference it did not read still refuses the merge"
  assert_contains "$out" "onto the base:" "with the refusal the run's own record is read from"
  assert_contains "$out" "uncommitted.txt" "naming the first path the item's record carries"
  assert_contains "$out" "left-behind.txt" "and every further path beside it"
  assert_eq "2" "$(printf '%s\n' "$out" | sed -n '/onto the base:/,$p' | tail -n +2 | sed '/^$/d' | wc -l | tr -d ' ')" \
    "one path a line, so the run records two paths and not one joined clause"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "and the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached the base although the merge was refused"
}
case_worktree_anIdeBuildDirectoryDoesNotBlockTheMerge() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p w base branch tip out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")
  mkdir -p "$p/architecture/bin" && printf 'class\n' > "$p/architecture/bin/Thing.class"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1) || fail "the merge was refused on a build directory: $out"
  assert_eq "$tip" "$(git -C "$p" rev-parse main)" "the base is the branch, fast-forwarded over the IDE's output"
  assert_eq "?? architecture/" "$(git -C "$p" status --porcelain -- architecture)" \
    "and the directory the editor wrote is still there, in no commit of the merge"
}
case_worktree_aTrackedEditStillBlocksTheMerge() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p w base branch out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # A *tracked* file whose name the ignore list covers: only an untracked entry may be dropped, so a modification of
  # this one still refuses. It is committed before the run starts, so `init_state` records a base that carries it and
  # the edit below reads as ` M`, not `??` (round 3, 2026-11-18).
  printf 'tracked\n' > "$p/keep.tmp"
  git -C "$p" add keep.tmp >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm "chore: a tracked file the ignore list would match" >/dev/null 2>&1 ||
    fail "could not commit the tracked file"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  assert_eq "keep.tmp" "$(git -C "$p" ls-files keep.tmp)" "the file this case edits is tracked, not created by it"
  printf 'a tracked edit\n' >> "$p/keep.tmp"
  assert_eq " M keep.tmp" "$(git -C "$p" status --porcelain -- keep.tmp)" \
    "and the edit reads as a modification of a tracked file"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a tracked edit still refuses the merge, whatever the ignore list says: $out"
  assert_contains "$out" "not clean" "with the landing's own reason"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "and the base did not move"
}
case_worktree_refusesToReplayABranchTheBaseDoesNotDescendFrom() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w moved out status branch tip
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")

  # the base moves after the run recorded it, and the record follows the tree — which is what the run itself
  # does after a merge, so the branch is measured against the base that is actually checked out
  printf 'the owner\n' > "$p/owner.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "the owner's commit" >/dev/null 2>&1 ||
    fail "could not move the base"
  moved=$(git -C "$p" rev-parse main)
  run_state "$p" set-base "$moved" >/dev/null || fail "could not record the moved base"

  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a branch the base does not descend from is refused"
  assert_contains "$out" "does not descend" "the refusal says why"
  assert_eq "$moved" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the branch was replayed onto a tree nobody reviewed"
  if git -C "$p" merge-base --is-ancestor "$tip" main; then
    fail "the refused branch's commit reached the base"
  fi
  assert_eq "$moved" "$(run_state "$p" get run.base)" \
    "and the run's record still names the base it compared the branch against"
}
case_worktree_refusesToMergeIntoATreeOffTheBaseBranch() {
  # files: tools/loop/state.sh tools/loop/worktree.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local p w base branch tip out status off
  p=$(new_project); w="$p/.pi/worktrees/loop"
  init_state "$p" 1 90
  base=$(run_state "$p" get run.base)
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  run_worktree "$p" start-item 21 demo >/dev/null || fail "the item did not start"
  branch=fix/issue-21-demo
  printf 'the fix\n' > "$w/demo-fix.txt"
  git -C "$w" add -A >/dev/null 2>&1
  git -C "$w" -c user.name=selftest -c user.email=selftest@example.invalid commit -qm "fix: demo (#21)" >/dev/null 2>&1 ||
    fail "could not commit the fix"
  tip=$(git -C "$p" rev-parse "$branch")

  # a person switches the project's own tree while the run is open, and the item's branch is fast-forwardable
  # from where they left it — the shape the silent absorb needs
  git -C "$p" switch -c a-persons-branch >/dev/null 2>&1 || fail "could not switch the project tree"
  off=$(git -C "$p" rev-parse a-persons-branch)

  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a project tree off the base branch refuses the merge"
  assert_contains "$out" "a-persons-branch" "the refusal names the branch the tree is on"
  assert_contains "$out" "main" "and the base branch it would have landed on"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  assert_eq "$off" "$(git -C "$p" rev-parse a-persons-branch)" \
    "and the branch the tree is on absorbed nothing, so no third branch carries the item's commits unseen"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached a tree off the base branch"

  out=$(run_worktree "$p" adopt-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "adoption into a tree off the base branch is refused too"
  assert_contains "$out" "a-persons-branch" "and names the branch the tree is on"
  [ ! -f "$p/demo-fix.txt" ] || fail "adoption landed the work in a tree off the base branch"
  if git -C "$p" merge-base --is-ancestor "$tip" a-persons-branch; then
    fail "the item's commit reached the branch the tree was left on"
  fi

  # The clause has a second arm: a detached HEAD has no branch to name, so the guard names the state. Left there, the
  # tree refuses the same two commands before anything is merged into it.
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return the project tree to the base branch"
  git -C "$p" switch --detach >/dev/null 2>&1 || fail "could not detach the project tree's HEAD"
  out=$(run_worktree "$p" merge-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "a project tree on a detached HEAD refuses the merge"
  assert_contains "$out" "detached HEAD" "the refusal names the state instead of a branch"
  assert_contains "$out" "main" "and the base branch it would have landed on"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/demo-fix.txt" ] || fail "the fix reached a tree on a detached HEAD"

  out=$(run_worktree "$p" adopt-item 21 "$branch" 2>&1); status=$?
  assert_eq "5" "$status" "adoption into a tree on a detached HEAD is refused too"
  assert_contains "$out" "detached HEAD" "and names the state instead of a branch"
  [ ! -f "$p/demo-fix.txt" ] || fail "adoption landed the work in a tree on a detached HEAD"
  if git -C "$p" merge-base --is-ancestor "$tip" HEAD; then
    fail "the item's commit reached the detached HEAD"
  fi
}
case_worktree_theNamedChangeIsCopiedIntoTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local p w out record
  p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  ln -s /etc/hostname "$p/openspec/changes/add-prepared-change/escape-link" ||
    fail "could not create the fixture's symlink"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"

  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change) ||
    fail "start-item refused the prepared change: $out"
  [ -f "$w/openspec/changes/add-prepared-change/proposal.md" ] ||
    fail "the change's proposal was not copied into the worktree"
  [ -f "$w/openspec/changes/add-prepared-change/specs/demo/spec.md" ] ||
    fail "the change's spec delta was not copied into the worktree"
  [ -f "$w/openspec/changes/add-prepared-change/evidence/readme.txt" ] ||
    fail "the change's evidence directory was not copied into the worktree"
  [ -e "$w/openspec/changes/add-prepared-change/escape-link" ] &&
    fail "the copy recreated a symlink out of the change directory"

  record=$(run_state "$p" get '.changeCopies["31"]') || fail "the copy was not recorded in the run's state"
  assert_eq "openspec/changes/add-prepared-change" "$(printf '%s' "$record" | jq -r '.source')" \
    "the recorded source"
  [ "$(printf '%s' "$record" | jq -r '.files')" -ge 4 ] ||
    fail "the recorded file count does not name what was copied: $record"
  [ "$(printf '%s' "$record" | jq -r '.bytes')" -gt 0 ] || fail "the recorded size is not a measurement: $record"
  assert_contains "$out" "change: openspec/changes/add-prepared-change copied into the worktree" \
    "the start names the copy"
}

case_worktree_aChangeTheBaseCarriesIsUsedAsItStands() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/worktree.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  # The other half of issue #1873. A tier-b item could be worked in exactly one state — the plan in the working tree and
  # not in the base — and the two states either side of it were dead ends: absent, where the pre-screen excludes the
  # item as `change-unreadable` and no run ever writes the plan, and in the base, where `start-item` refused it and the
  # run recorded the item `settled`. Nine items sat in the second state on 2026-12-31. A plan the base carries is the
  # plan this item works, and the worktree is cut from that base, so there is nothing to copy and nothing to refuse.
  local p w out
  p=$(new_project); w="$p/.pi/worktrees/loop"
  tier_b_change "$p" add-prepared-change
  git -C "$p" add -A >/dev/null 2>&1 || fail "could not stage the prepared change"
  git -C "$p" -c user.email=t@example.invalid -c user.name=t commit -qm 'the plan, committed on the base' >/dev/null 2>&1 ||
    fail "could not commit the prepared change on the base"
  git -C "$p" rev-parse --verify --quiet HEAD:openspec/changes/add-prepared-change >/dev/null ||
    fail "the fixture did not put the change in the base"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"

  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-prepared-change 2>&1) ||
    fail "start-item refused a change the base carries, which is the dead end #1873 names: $out"
  assert_contains "$out" "the base already carries" "the start says the base is where the plan came from"
  [ -f "$w/openspec/changes/add-prepared-change/proposal.md" ] ||
    fail "the worktree does not carry the change it was cut from"
}
case_worktree_aMissingChangeRefusesTheItem() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local p w out status
  p=$(new_project); w="$p/.pi/worktrees/loop"
  export PI_STUB_LOG="$p/pi.log"
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null 2>&1 || fail "worktree create failed"

  out=$(run_worktree "$p" start-item 31 a-prepared-change --change add-absent 2>&1); status=$?
  assert_eq "5" "$status" "a change the tree does not hold refuses the item"
  assert_contains "$out" "openspec/changes/add-absent" "the refusal names the path the run looked for"
  assert_eq "" "$(git -C "$w" branch --format='%(refname:short)' | grep '^fix/issue-31-' || true)" \
    "no branch was cut for a refused item"
  [ -e "$w/openspec/changes/add-absent" ] && fail "the refusal created an empty change directory"
  [ -e "$PI_STUB_LOG" ] && fail "a child process was started for a refused item"
  assert_eq "" "$(run_state "$p" get '.changeCopies["31"] // ""')" "a refused copy is not recorded"
}
case_worktree_aFailedRequestReadIsRetriedBeforeBranchesAreKept() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json tools/issues/tests/fixtures/
  local d p origin out
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  set_origin "$p" "$origin" || fail "could not add the remote"
  git -C "$p" push -q origin main >/dev/null 2>&1 || fail "could not publish the base"
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the landed branch"
  printf 'the landed fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit the landed branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge the landed branch"
  git -C "$p" push -q origin main fix/issue-1-landed >/dev/null 2>&1 || fail "could not publish the landed branch"
  git -C "$p" branch -D fix/issue-1-landed >/dev/null 2>&1 || fail "could not drop the local copy"
  mkdir -p "$d/gh" || fail "could not make the forge fixture directory"
  printf '[{"number":7,"headRefName":"fix/issue-1-other","state":"OPEN"}]\n' > "$d/gh/prs.json" ||
    fail "could not write the pull-request fixture"
  # The first read of the open requests fails and the second answers; the seam's own transient retry is off so the
  # read's own bounded retry is what is measured.
  out=$(GH_STUB_DIR="$d/gh" GH_STUB_TRANSIENT_FAIL="pr list" GH_STUB_TRANSIENT_TIMES=1 \
        GH_STUB_TRANSIENT_STATE="$d/read-count" ISSUES_GH_RETRY_DELAYS="" \
        LOOP_RETRY_OPEN_PRS_DELAYS="0 0" \
        run_worktree "$p" prune-landed --apply 2>&1) ||
    fail "the sweep failed on a retried read: $out"
  assert_contains "$out" "removed origin/fix/issue-1-landed" \
    "the sweep did not remove the landed head after retrying the failed read"
  assert_eq "" "$(git -C "$origin" for-each-ref --format='%(refname:short)' 'refs/heads/fix/*')" \
    "a remote ref was kept after the read answered on retry"
  assert_eq "1" "$(cat "$d/read-count" 2>/dev/null)" "the forge read was not attempted more than once"
  # Still failing after the bounded retries keeps every remote ref and names the count in one line.
  git -C "$p" switch -c fix/issue-2-landed >/dev/null 2>&1 || fail "could not create the second landed branch"
  printf 'the second landed fix\n' > "$p/landed-2.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the second landed one (#2)" >/dev/null 2>&1 || fail "could not commit the second landed branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to the base"
  git -C "$p" merge --ff-only fix/issue-2-landed >/dev/null 2>&1 || fail "could not merge the second landed branch"
  git -C "$p" push -q origin main fix/issue-2-landed >/dev/null 2>&1 || fail "could not publish the second landed branch"
  git -C "$p" branch -D fix/issue-2-landed >/dev/null 2>&1 || fail "could not drop the local copy of the second branch"
  out=$(GH_STUB_DIR="$d/gh" GH_STUB_READ_FAIL="pr list" LOOP_RETRY_OPEN_PRS_DELAYS="0 0" \
        run_worktree "$p" prune-landed --apply 2>&1) ||
    fail "the sweep failed on an unread forge: $out"
  assert_contains "$out" "1 kept (the open pull requests could not be read)" \
    "the failed read is not named by the count it kept"
  assert_eq "fix/issue-2-landed" "$(git -C "$origin" for-each-ref --format='%(refname:short)' 'refs/heads/fix/*')" \
    "a remote ref was removed while the open pull requests could not be read"
}
case_worktree_aKeptAttemptSetIsBounded() {
  # files: tools/loop/lib.sh tools/loop/worktree.sh tools/loop/loop.conf tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  # Keeping every attempt is not keeping work (issue #1667): an item that never lands leaves one set-aside branch per
  # pass — 316 of them over 21 items on 2026-12-24, 67 for one item — so the item keeps its newest `LOOP_ATTEMPTS_KEPT`
  # and the older names are deleted. No commit goes with them: an attempt is a name over commits the next one carries.
  local p out kept
  p=$(new_project)
  init_state "$p" 1 90
  git -C "$p" switch -c fix/issue-24-attempt >/dev/null 2>&1 || fail "could not create the attempt's branch"
  printf 'the attempt\n' > "$p/attempt.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: an attempt (#24)" >/dev/null 2>&1 || fail "could not commit the attempt"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not return to the base"
  # Five attempts of one item, oldest first, each a name over the same commit.
  for n in 1 2 3 4 5; do
    git -C "$p" branch "loop/leftover/issue-24-attempt-2026010${n}T000000Z" fix/issue-24-attempt >/dev/null 2>&1 ||
      fail "could not set attempt $n aside"
  done
  git -C "$p" branch -D fix/issue-24-attempt >/dev/null 2>&1 || fail "could not drop the attempt's branch"
  out=$(run_worktree "$p" prune-old-attempts 24 2>&1) || fail "the prune failed: $out"
  kept=$(git -C "$p" for-each-ref --format='%(refname:short)' 'refs/heads/loop/leftover/issue-24-*' | grep -c . || true)
  assert_eq "3" "$kept" "the item keeps its newest three attempts: $out"
  assert_contains "$out" "pruned loop/leftover/issue-24-attempt-20260101T000000Z" "the oldest name is named as it goes"
  git -C "$p" rev-parse --verify --quiet "refs/heads/loop/leftover/issue-24-attempt-20260105T000000Z" >/dev/null ||
    fail "the newest attempt was pruned"
}
