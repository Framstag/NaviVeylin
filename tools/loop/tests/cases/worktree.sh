#!/usr/bin/env bash
# The `worktree#` cases — bodies only (issue #1130). the worktree: the branch, the commit, the base and the leftovers.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

# The throwaway repository has no submodule and no vendored dependency, so the seed's submodule step is a
# no-op there (it is exercised only against this repository); what the case asserts is the state after
# seeding — the directory populated, the local properties and the gitignored skills present, none of
# which a fresh worktree inherits.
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
# A kept worktree is reused by switching it to the new base, and the switch moves the superproject's gitlink
# while the module's own worktree stays on the pin the previous branch recorded. The tree is dirty the moment it is
# switched: `start-item` refuses it, `run.sh` records the stop, and the run ends with no item the dirt can be
# attributed to (issue #309). The fresh path places the module it inherits nothing of
# (`worktree#checksOutTheSubmoduleTheLoopConfigNames`); the reused path owes the same placement for the module it
# does inherit.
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
# The pin a base records may be a commit only the root tree's module holds — a bump landed before its submodule
# branch was pushed. The module inside a worktree is a clone of its own, with the project's URL, so the update ends
# in `upload-pack: not our ref`, the module stays on its old pin and the superproject reports that as dirt under no
# item: the whole run ends on it (measured 2026-10-28 — a run with 600 minutes of budget stopped after 69 seconds
# on `M app/src/main/cpp/libosmscout`). The placement fetches the pin from the root tree's module, which is a clone
# the worktree can read (measured 2026-10-28).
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
# A branch that carries an archived change of its own is the one `start-item` must not overwrite: the change
# and whatever evidence it holds are an attempt's verdict, and only a finished change may be adopted — a blocked
# one (no green verification, or a reviewer's refusal in the change) is the owner's decision.
# The reuse is decided by patch identity too: a branch whose every commit the base carries by patch carries no
# work of its own, however it was landed, so the item starts instead of blocking for ever (#228).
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
# A branch that carries commits and no archived change of its own is a *blocked* attempt: starting over throws
# nothing away, because the branch is renamed aside rather than deleted — so the item is worked instead of being
# parked on a decision nobody stated (#232). #230 was parked this way from 2026-10-21 and its fix stayed on the
# branch while `main` kept the defect.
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
# The same branch rule for the phase a bound cut (issue #788): a reviewer's refusal whose rework the run ended is
# nothing a person can answer, so the branch is set aside and the item is worked — never parked as a question the
# loop asked itself, which is the shape that refused the next run at the decision cap.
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
# A branch the run set aside is a previous attempt's only copy, and what protects it is the reading every other
# branch gets — patch identity, never ancestry. Nothing enumerated the set-aside namespace, so a set-aside branch
# whose work had landed by hand stayed for ever: measured 2026-11-06, eight such branches of one to four commits
# each, and neither removal path named one of them (issue #803).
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
# The other half of the same reading: a set-aside branch whose patches the base does not have is the attempt's
# only copy, so both removal paths keep it — and name it, which is what nothing did before. The attempt's own
# branch is deleted here, so the set-aside ref is the only thing that reaches its commit.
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
# `carried_change` asks which archived change the branch is *credited* with. A stale branch inherits the files
# another item's commits added, so counting every archive directory the base does not have credits the branch
# with work it never did — and the refusal then names a change that belongs to another issue. Measured on #230:
# its branch held #126's commit, and the adoption refusal named 2026-10-19-fix-i18n-gate-state-field-text
# (issue #232).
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
# `tools/**` is the class the loop works most, and its gate is the shell suites: a green gate leaves the suite's
# console log, a `PASS <group>#<case>` line and the exit status, and no JUnit file a worker copies by hand. The
# verification record adoption reads was the JUnit shape alone, so such a branch read `archived-not-green` however
# green its gate was — measured 2026-11-21 on three branches one run left behind, each carrying one archived change
# and its `PASS` log, and the two branches of the same run that carried an XML read `adoptable` (issue #997). The
# `PASS` line is the suite's own case verdict and the line the gate derives its tally from, so a log carrying a suite's
# worth of them, and naming no failing case, is a measurement and not prose — one case's own log is not (issue #1036).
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
# A suite log is the verification because it carries the suites the change touches; one case's own log is the other half
# of a red proof — the case the blocked attempt's focused run happened to pass beside the gate that refused the change.
# The `.log` arm accepted any such file, so a branch whose own gate read `failures=1` was adopted on the strength of the
# one case its run had passed (issue #1036, measured on #1006's branch: nine evidence files, three one-line logs
# accepted, `gate-red-policy-case.log` and `red-on-HEAD.log` beside them, and its tail reading `LOOP-VERDICT: blocked`).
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
# The item a run blocked is its owner's, and the branch that run left must not be adopted by the next one (#1035).
# The verdict is a line in the run's own tail report, under the item's own directory — machine-local — so `end-item`
# carries it onto the branch as the archived change's `evidence/gate-red.log`, and the state reads that record before it
# asks whether the change is verified: a blocked attempt's evidence holds the logs its focused runs made, and a green
# one among them is exactly what made the branch adoptable.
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
# A kept worktree is the next run's warm *checkout* — the sources and the git state — and not a warm
# *build* (issue #210): the run removes the module build directories the project records
# (`LOOP_WORKTREE_SCRATCH_PATHS`) when it keeps the tree. Measured 2026-10-20: the kept worktree was 3.2 GB,
# of which `app/build` alone was 1.9 GB, and nothing removed it. The removal is confined to the tree: a
# recorded path that is a symlink out of it is left exactly where it is, and so is everything git holds.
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
  assert_eq "$(git -C "$p" rev-parse main)" "$(git -C "$w" rev-parse HEAD)" \
    "the kept worktree still holds the item's commit"
  bytes=$(printf '%s\n' "$out" | sed -n 's/.*removed from the kept worktree: \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$bytes" ] || fail "the run does not say how much build output it removed: $out"
  [ "$bytes" -ge 102400 ] || fail "the run reports $bytes B removed, fewer than the 102400 B the child built"
}
case_worktree_noPushWithoutTheFlag() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p trace hits
  # The engine's scripts, not this suite's own test code: the suite lives under `tools/loop/tests/` and names
  # every word it looks for here, so the directory is excluded rather than the word.
  hits=$(grep -rn 'gh pr create' "$LOOP_PROJECT_ROOT/tools/loop/" --exclude-dir=tests || true)
  [ -z "$hits" ] || fail "the loop opens a change request: $hits"
  assert_eq "1" "$(grep -c 'push_branch()' "$LOOP_ENGINE/leftovers.sh")" "the push is one named call"
  assert_eq "1" "$(grep -c 'push_branch "' "$LOOP_ENGINE/run.sh")" \
    "and one call site: the loop over the two refs a run asked to publish leaves (issue #1027)"
  assert_contains "$(grep -B2 'push_branch "' "$LOOP_ENGINE/run.sh")" 'push" = yes' "the call site is guarded by the flag"
  assert_contains "$(grep 'for publish_ref in ' "$LOOP_ENGINE/run.sh")" 'fix/issue-$issue-$slug' \
    "the item's branch is one ref it publishes"
  assert_contains "$(grep 'for publish_ref in ' "$LOOP_ENGINE/run.sh")" 'loop_base_ref' \
    "and the base it landed on is the other"

  # A default run does not push: git's own trace is the log (git is never stubbed — D13).
  d=$(scratch); p=$(new_project)
  trace="$d/git.trace"
  export GIT_TRACE="$trace"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  [ -s "$trace" ] || fail "git was not traced, so the case would prove nothing"
  assert_eq "0" "$(grep -c 'git push' "$trace" || true)" "a run that was not asked to publish does not push"
}
# The push runs after the item is done, and a closed item's branch is gone by then: the run merged it and the
# release deleted it. `git push origin fix/issue-N-…` with no such local ref fails with `src refspec … does not
# match any`, so a run asked to publish printed git's two error lines for the branch it had removed itself
# (measured 2026-10-23 on #277, in a run that read green everywhere else). The flag publishes what still exists;
# a merged and released branch is a named skip.
case_worktree_pushSkipsABranchItAlreadyMerged() {
  # files: tools/loop/worktree.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out branch
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  # A remote that answers: without one, a push of a branch that *does* exist would fail as well, and the case
  # could not tell the skip from a remote that is not there.
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the remote"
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
# A landing merges into the **project tree's local base** (`tools/loop/worktree.sh:772`), and the run's only push
# published the item's branch, so `--push yes` left `main` local while `origin/main` stood where a person's last push
# left it: measured 2026-11-22, 29 commits over six hours that CI's `Build Debug APK` never compiled, and the
# `broken-main` sensor read that remote failure back as today's condition (#1011, and #986 before it). The fixture is
# the remote those landings left behind: a bare remote whose base stands at the commit the run starts from.
case_worktree_publishesTheBaseItLandedOn() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/worktree.sh tools/loop/lib.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out before landed d2 p2 origin2 out2
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the remote"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the remote"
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
  git -C "$p2" remote add origin "$origin2" >/dev/null 2>&1 || fail "could not add the refusing remote"
  out2="$d2/run.txt"
  run_one_item "$p2" "$d2" --review on --push yes >"$out2" 2>&1 || fail "the second run itself failed: $(cat "$out2")"
  assert_contains "$(cat "$out2")" "the push of main failed" \
    "a base publish that fails names the branch it could not publish"
  assert_contains "$(cat "$out2")" "its commits stay in the run tree, not on the remote" \
    "and says where the commits stayed"
  assert_eq "1" "$(grep -c 'the push of main failed' "$out2")" "the failed base publish is not retried"
}
# A publish the remote refused was one stderr event nothing read (issue #1027): `push_branch` ended on its
# `publish-failed` arm with a success status, `run.sh` read nothing back, and the item was closed on a head no remote
# carried while the report called its branch removable. The refusal is read at the call site, written beside the
# landing's sha and printed where the leftovers are named — so a reader comparing a closure's sha with the remote has
# the sentence that explains the difference.
case_worktree_aRejectedPushIsRecordedOnTheItem() {
  # files: tools/loop/run.sh tools/loop/leftovers.sh tools/loop/state.sh tools/loop/report.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p origin out sf issue before
  d=$(scratch); p=$(new_project); origin="$d/origin.git"
  # A remote that refuses every push is the state the item was filed on: two refused pushes in a run that closed
  # normally, one of them the base itself.
  git init -q --bare "$origin" >/dev/null 2>&1 || fail "could not create the refusing remote"
  printf '#!/bin/sh\nexit 1\n' > "$origin/hooks/pre-receive" || fail "could not write the refusing hook"
  chmod +x "$origin/hooks/pre-receive" || fail "could not make the hook executable"
  git -C "$p" remote add origin "$origin" >/dev/null 2>&1 || fail "could not add the refusing remote"
  out="$d/run.txt"
  run_one_item "$p" "$d" --review on --push yes >"$out" 2>&1 || fail "the run itself failed: $(cat "$out")"
  sf=$(state_file "$p")
  assert_eq 1 "$(jq -r '[.run.publishRefused[]? | select(.branch == "main")] | length' "$sf")" \
    "the base a refusal kept off the remote is recorded on the run"
  assert_eq "$(git -C "$p" rev-parse main)" \
    "$(jq -r '.run.publishRefused[] | select(.branch == "main") | .sha // ""' "$sf")" \
    "the record carries the local head the push tried to publish"
  assert_eq "" "$(jq -r '.run.publishRefused[] | select(.branch == "main") | .remote // ""' "$sf")" \
    "and the remote names nothing instead, because it never carried the branch"
  assert_contains "$(run_report "$p")" "publish refused: 1 — main (local " \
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
# A refusal a later round did not repeat is not the branch's verdict (issue #975). The sweep read the branch for
# *any* `review-failed-round-*.md`, which was sound while only a last-round refusal was written: with every round's
# answer recorded, a branch that refused round 1 and passed round 2 would be kept for ever and named refused,
# though the base carries its work and the branch's own last answer says it passed.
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
# A round the reviewer *never answered* looks exactly like a round that passed, from outside: the run writes a
# verdict on the branch only when the reviewer refuses, so a reviewer killed mid-answer leaves no trace at all.
# Measured 2026-10-22: the round-2 reviewer of item #249 was killed, its report was 0 bytes, the next run read the
# branch as a finished attempt, merged it into `main` and closed the item — although no reviewer had graded the
# change (issue #262). The round is therefore announced on the branch *before* the reviewer starts, so an answer
# that never arrives is a fact a later run reads: the branch is not adopted, and its silence is the owner's.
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
# The success path's merge is a fast-forward in the project's own tree, where the base branch is checked out,
# so it is refused when that tree is not clean — merging over uncommitted work would attribute it to the item —
# and when the branch does not descend from the base the run recorded. A refusal moves nothing, and a run that
# read the refusal as a closure would say `status/fixed-by` about a fix only a branch has; the same command on a
# clean tree is the merge the run's own success path takes (issue #229). What the dirt *is* is the reading the case
# beside this one hands in (issue #862).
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
# A landing is handed the run's own reading of the project's tree (issue #862): both merges used to refuse any
# `git status` output with no attribution clause, while the run's rule for that same tree is that a difference it can
# tie to no process of its own is recorded and decides nothing (#286, #274). So a difference one of its readings *did*
# place still refuses — the arm that keeps a merge from swallowing work a child is writing there — and one it placed
# in nothing of its own is recorded, with the paths, and merged over.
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
# The refusal's other arm: a branch whose commits are not on top of the base the run recorded is a tree nobody
# reviewed. The recorded base is what decides, so a base that moved under the branch — a person's commit, a
# hand-merged attempt — refuses it instead of replaying the change onto the moved tree (issue #229).
# A path no child of the run could have written is not a write, and the landing has to read that too (issue #962): a
# language server compiles into `bin/` at a module root, `.gitignore` does not cover it, and `git status --porcelain`
# calls the tree dirty for as long as the IDE is open — so `merge-item` refused a landing on `?? architecture/bin/`
# while the extension recreated the directory inside the same command. The item's work is on the base, and the tree the
# IDE is writing in is left exactly as it was.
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
# …and the filter is not a licence: a tracked file a child modified is a write whatever its name, so the landing still
# refuses, with the reason it always gave (issue #962).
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
# The landing step merges into the project's **own tree**, and what a merge there moves is the branch that tree has
# checked out — never "the base" in the abstract. `check_base` compares the base *ref* with the base this run
# recorded, which answers nothing about the checkout: a person switching the project tree while the run is open
# either gets a failed fast-forward at the merge (an item's whole budget spent for a refusal a guard could have
# taken first) or, when the checkout merely fast-forwards to the item's branch, has the merge absorbed by that
# branch while the base stays where it was — the run then re-reads the unchanged base, records it, and closes the
# item with its fix on neither (issue #308, from the read-only review of #301, 2026-10-24). The merge verifies the
# precondition it depends on and names both branches it found; the pre-screen's adoption merges into the same
# tree, so its refusal is this one and is taken before the evidence it would check the branch for. A detached HEAD
# is the same refusal with no branch to name: the guard reads the checkout, so the state is named instead.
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
# The worktree is cut from the base and an unarchived change is gitignored, so the change a person wrote and gated
# reaches the worker only because the run copies it in at the item's start. The copy is whole, is recorded in the
# state, and follows no symlink out of the source directory.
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
# A change name no directory holds is a refusal before a branch or a child exists — never an empty directory, which
# would hand a worker a change with nothing in it.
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
