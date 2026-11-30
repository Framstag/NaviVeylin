# run-5 — the `run#` group's bodies 99.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# The merge is only taken on a verification that is green: a branch whose archived change carries no passing
# verification record — a blocked attempt carries only the red-on-HEAD XML — keeps its refusal, its escalation
# and the person who owns the decision, and nothing is merged (issue #176).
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
  assert_contains "$out" "carries no green verification record" "the refusal names what it looked for"
  assert_eq "$base" "$(git -C "$p" rev-parse main)" "the base did not move"
  [ ! -f "$p/openspec/changes/archive/2026-01-01-fix-adopted/proposal.md" ] ||
    fail "the change was merged although its verification is not green"
  assert_eq "0" "$(jq -r '.items | length' "$(state_file "$p")")" "no item was recorded as merged"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$(state_file "$p")")" \
    "the branch is still the owner's decision"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .reason' "$(state_file "$p")")" "$branch" \
    "the recorded verdict names the branch"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the previous attempt's work is escalated, not thrown away"
  assert_contains "$log" "$branch" "and the escalation names the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
# An adoption's refusal is the adoption's own result, not the owner's question (#794). A branch the pre-screen
# excluded is decided by what it carries, and its refusal has two kinds: one about the branch's own evidence —
# no archived change of its own, no green verification, a reviewer's refusal — which is the owner's, and one
# about the merge's inputs — the tree it lands in, the base it replays onto, the replay itself — which is the
# loop's, because the next run finds the first clean once the dirt is gone. `adopt_finished_exclusions` printed
# both and discarded both (`adopt_finished_attempt "$issue" "$branch" >&2 || true`), so the tracker kept only
# the pre-screen's reading of the same branch and the item was escalated. Measured 2026-11-06 on #760: excluded
# at 06:28Z for a branch `branch-state` read `adoptable` the whole time, whose adoption had failed on a project
# tree that was not clean — 12 h after the owner had answered the item's only real question, and one of the ten
# decision slots of that run.
# The same rule at the pre-screen's adoption (issue #862). `adopt-item` merged a previous attempt's finished branch
# onto the base only over a tree `git status` found clean, and the tree it lands in is the project's own — the one a
# person edits while a run is open. The run has read that tree once already: its pre-flight refuses one that is not
# clean (#798), and no child of this run exists before the pre-screen, so a difference the adoption meets there is
# one this run can tie to nothing of its own. It is recorded and merged over, exactly as it decides nothing anywhere
# else — the item's work finished, was verified and was reviewed, and it is not dropped for a path its own attempt
# never wrote (issue #862's count: 5 of the 145 archived states carry `unmergeable`).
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
# The kept worktree is deliberate (the next run inherits its warm checkout) and refusing a previous run's
# leftovers is the right rule — but the refusal has to name the item the leftovers belong to, be recorded
# and be reported, and it has to be reached before the run pays for anything else (issue #173): a refusal
# that ends a run with an exit code and no item is the "nothing processed and no reason" outcome the report
# exists to prevent, on the path where it is most likely — a killed or crashed run.
case_run_dirtyKeptWorktreeIsARecordedRefusal() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status log head_before
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  assert_eq "fix/issue-21-" "$(cut -c1-13 "$p/.pi/worktrees/loop/.pi/loop-branch")" \
    "the kept worktree's branch marker names the item it is on"
  printf 'the previous run left work behind\n' > "$p/.pi/worktrees/loop/leftover.txt"
  head_before=$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "a kept worktree that is not clean refuses the run"
  assert_not_contains "$out" "pre-screen:" "the refusal is reached before the pre-screen is paid for"
  assert_contains "$out" "leftover.txt" "it names the files it will not carry"
  assert_contains "$out" "#21" "and the item the leftovers belong to"
  assert_contains "$out" "agent-issue-loop — " "the run's report is printed"
  assert_eq "21" "$(jq -r '.items[0].issue' "$(state_file "$p")")" "the refusal is recorded as an item"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "and it is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "not clean" "with the refusal as its reason"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "the kept worktree is not clean" \
    "and the refusal is the run's own stop reason, so the report names it instead of a killed process"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "leftover.txt" \
    "and the stop reason names the files the refusal printed"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the leftovers are escalated to a person"
  assert_contains "$log" "fix/issue-21-" "with the branch as evidence"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started"
  [ -f "$p/.pi/worktrees/loop/leftover.txt" ] || fail "the leftovers were discarded without --reset-worktree"
  assert_eq "$head_before" "$(git -C "$p/.pi/worktrees/loop" rev-parse HEAD)" "and nothing was committed"
}
# `--reset-worktree` is the start-time repair the refusal names: it says what it discards before discarding
# it, it takes neither the commits on the previous branches nor the tracker with it, and it is never
# implied — without the flag the leftovers stay and the run refuses (issue #173).
case_run_resetWorktreeDiscardsWhatItNames() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  printf 'the previous run left work behind\n' > "$p/.pi/worktrees/loop/leftover.txt"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "0" "$status" "the run starts once the leftovers are discarded"
  assert_contains "$out" "reset-worktree" "the repair names itself"
  assert_contains "$out" "leftover.txt" "and names what it discards before discarding it"
  [ ! -f "$p/.pi/worktrees/loop/leftover.txt" ] || fail "the named leftover survived --reset-worktree"
  assert_eq "" "$(git -C "$p/.pi/worktrees/loop" status --porcelain)" "the kept worktree is clean again"
  assert_contains "$out" "nothing eligible" "and the run then answers to the backlog, not to the leftovers"
  # The repair discards what it names and nothing else: the work the previous run did is in the base, and the
  # base still carries it (the run removed that run's branch, because the run merged it).
  git -C "$p" ls-tree -r --name-only main | grep -q 'openspec/changes/archive/2026-01-01-fix-demo/proposal.md' ||
    fail "the repair discarded the work the previous run did"
}
# A kept worktree whose only dirt is the module on another pin is not work: nothing inside the module was written,
# and placing the pin the base records loses nothing. The run repairs it and goes on where it used to refuse — and
# `--reset-worktree`, the only repair the refusal named, ran the same update that had already failed (measured 2026-10-28).
case_run_placesTheModuleAndGoesOnWhenTheOnlyDirtIsThePin() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p wt out status
  d=$(scratch); p=$(new_project); wt="$p/.pi/worktrees/loop"
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  # The module left on the base's other pin: the dirt neither `reset --hard` nor `clean -fd` reaches (issue #310),
  # and the state `create` itself used to leave on a bumped base when the placement could not fetch the pin.
  submodule_in_worktree "$wt" "$SUB_FIRST"
  assert_eq " M app/src/main/cpp/libosmscout" "$(git -C "$wt" status --porcelain)" \
    "the fixture leaves the module's pin as the tree's only dirt"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "the run is not refused on dirt that is no item's work: $out"
  assert_contains "$out" "only the module on another pin" "the repair says what it found"
  assert_contains "$out" "nothing eligible" "and the run then answers to the backlog, as a clean start does"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the tree is clean after the repair"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "and the module is on the pin the base records"
  return 0
}
# A pin no clone this host can read is refused before the pre-screen is paid for, not after the queue is built: the
# run used to spend its whole start-up and then stop under no item, naming no pin and no repair (the second half of
# the measurement above).
case_run_aPinNoCloneHoldsIsRefusedBeforeThePrescreen() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out status bogus
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  export GIT_ALLOW_PROTOCOL=file
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  bogus=1234567890123456789012345678901234567890
  git -C "$p" update-index --cacheinfo 160000,"$bogus",app/src/main/cpp/libosmscout >/dev/null 2>&1 ||
    fail "could not record the pin"
  git -C "$p" commit -qm 'a pin no clone holds' >/dev/null 2>&1 || fail "could not commit the pin"
  : > "${PI_STUB_LOG:-/dev/null}"
  out=$(run_loop "$p" --items 1 --minutes 90 2>&1); status=$?
  assert_eq "5" "$status" "a base pinning a commit no clone holds refuses the run"
  assert_not_contains "$out" "pre-screen:" "the refusal is reached before the pre-screen is paid for"
  assert_contains "$out" "1234567890" "the refusal names the pin"
  assert_contains "$out" "push origin" "and the repair that publishes it"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "submodule pin" \
    "the stop reason records it"
  assert_eq "" "$(cat "${PI_STUB_LOG:-/dev/null}" 2>/dev/null || true)" "no agent process was started"
  return 0
}
# The repair has to repair the dirt its own refusal names, and a submodule left on a commit the superproject does not
# record is dirt neither of its two verbs reaches: the index inside the module already matches its `HEAD`, so
# `reset --hard` has nothing to undo, and the module's path is tracked, so `clean -fd` leaves it alone. Measured
# 2026-10-25 in the kept worktree at #309: `git reset -q --hard && git clean -qfd` still printed the module path as
# modified, while `git submodule update --init --checkout <path>` made the status empty and left the module on the
# pin the base records (issue #310).
case_run_resetWorktreeSyncsTheSubmoduleTheResetCannotDiscard() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status wt
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  wt="$p/.pi/worktrees/loop"
  submodule_in_worktree "$wt" "$SUB_FIRST"
  [ -n "$(git -C "$wt" status --porcelain)" ] || fail "the fixture did not leave the submodule on another commit"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_contains "$out" "app/src/main/cpp/libosmscout" "the repair names the submodule it found dirty"
  assert_eq "" "$(git -C "$wt" status --porcelain)" "the repair leaves a tree the next start accepts"
  assert_eq "$SUB_SECOND" "$(git -C "$wt/app/src/main/cpp/libosmscout" rev-parse HEAD)" \
    "on the commit the superproject records"
  assert_eq "0" "$status" "so the run starts instead of refusing the same tree again"
  assert_contains "$out" "nothing eligible" "and it then answers to the backlog, not to the submodule"
}
# The repair is a claim about a tree, and a claim it cannot make is withdrawn in the run's own words: a module that
# carries a file of its own is dirt `reset --hard`, `clean -fd` and the checkout all leave in place, so the run names it
# and refuses to start rather than printing the "clean again" line the next start would contradict (issue #310).
case_run_resetWorktreeNamesTheDirtItCannotDiscard() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status wt
  d=$(scratch); p=$(new_project)
  submodule_fixture "$p" "$d"
  run_one_item "$p" "$d" >/dev/null || fail "the first run failed"
  wt="$p/.pi/worktrees/loop"
  submodule_in_worktree "$wt" "$SUB_SECOND"
  # A file the module itself carries: the superproject reports the module as modified, and none of the repair's verbs
  # removes it.
  printf 'a build artefact inside the module\n' > "$wt/app/src/main/cpp/libosmscout/leftover.txt"
  [ -n "$(git -C "$wt" status --porcelain)" ] || fail "the fixture did not leave the module dirty"
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario none)
  out=$(run_loop "$p" --items 1 --minutes 90 --reset-worktree 2>&1); status=$?
  assert_eq "5" "$status" "the repair refuses a tree it cannot make clean"
  assert_contains "$out" "cannot discard" "and says so in its own words"
  assert_contains "$out" "app/src/main/cpp/libosmscout" "naming what is left"
  assert_not_contains "$out" "is clean again" "never announcing a clean tree"
  assert_not_contains "$out" "pre-screen:" "and nothing is started"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "still not clean after --reset-worktree" \
    "the refusal is the run's stop reason, not only a line on the console"
  assert_contains "$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")" "app/src/main/cpp/libosmscout" \
    "and the reason names the dirt the refusal printed, so the record outlives the console"
  [ -f "$wt/app/src/main/cpp/libosmscout/leftover.txt" ] || fail "the refusal discarded what it said it could not"
}
# A start the worktree refuses mid-run is not the candidate's failure, and the work it names can be work this run
# itself has already recorded (measured 2026-11-10). `start-item` refuses a dirty tree ("one writer per tree"), and
# the run's catch-all arm ended the whole run on it: the item whose branch the marker names was already recorded by
# this run — blocked, with its own reason and its own escalation — so what the refusal protected (a record of the
# work) was in place, and the run discarded nothing and started nothing. Measured 2026-10-23 (#284): 166 minutes into
# an 8 h budget, 7 eligible items unworked; and 2026-11-10T08:19:24Z: #807 recorded at 11:27:56Z and the run stopped
# 262 of its 480 minutes later over that item's leftovers. Five of the ten runs the archive ended on this refusal had
# leftovers belonging to an item they had recorded themselves — 1 699 minutes unspent — which is why the rule is not
# "a dirty tree ends the run" but "work nothing records may not be discarded".
case_run_aRecordedItemsLeftoversAreKeptAndTheStartGoesOn() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/loop/lib.sh tools/pi-child-events.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json
  local d p out f reason log tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The dirt is staged where an item's own commit cannot take it: the stub installs a `pre-commit` hook that refuses
  # both of `end-item`'s commits, so #21 ends with its work still in the tree, as #807's did.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'h=$(git rev-parse --git-path hooks); mkdir -p "$h"; printf "#!/bin/sh\nexit 1\n" > "$h/pre-commit"; chmod +x "$h/pre-commit"'
  out=$(run_loop "$p" --items 2 --minutes 90 2>&1)
  f=$(state_file "$p")
  tree="$p/.pi/worktrees/loop"
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  # The item whose work the tree holds is recorded once, by its own arm, with its own reason and its own escalation.
  assert_eq "1" "$(jq -r '[.items[] | select(.issue == 21)] | length' "$f")" \
    "the item whose work the tree holds is recorded once, not once per account of it"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and it is blocked, which is what its own arm decided"
  assert_eq "agent/needs-decision" "$(jq -r '.items[0].escalatedLabel' "$f")" \
    "with the escalation its arm wrote, so the discard is not a silent one"
  # …and the work it left is written down **before** it is discarded (issue #308): the record is the whole reason the
  # dirt is discardable at all.
  [ -f "$patch" ] || fail "the work of an item this run recorded was discarded without a record: $out"
  assert_contains "$(cat "$patch")" "demo-fix.txt" "the patch carries the work the tree held"
  assert_contains "$out" "after this run recorded it" "the run says which item's work it discards, and why it may"
  assert_contains "$out" "keeping the work #21 left after this run recorded it:" \
    "the run writes that work down before it discards it, and names where"
  # The start that was refused is retried, so the item after the recorded one is worked rather than lost.
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item after the recorded one starts, so one item's leftovers no longer end its run: $out"
  assert_eq "2" "$(jq -r '.items | length' "$f")" "both items are recorded, the recorded one's leftovers notwithstanding"
  assert_not_contains "$out" "the item could not be started" \
    "so no start refusal ended the run for a tree whose work is recorded"
  assert_not_contains "$reason" "the worktree is not clean" "the stop is a count of items, not the tree: $reason"
  assert_contains "$reason" "item cap reached (2/2)" "and both items were worked: $reason"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'issue close' <<<"$log" || true)" "nothing is closed on a tree no commit could take"
}
# The dirt a run ended *itself* is not the dirt the mid-run refusal protects (issue #664). `keep_leftovers` writes
# what a cap-ended child left to the item's patch, the item is recorded blocked, and the tree stayed dirty — so the
# run's next start met the leftovers of the item the run had just ended and stopped the whole run on them, with the
# work it had just recorded beside them. Measured 2026-10-26: #310 was ended at its cap at 08:08:45Z, its patch was
# written at 08:08:38Z, the start of #309 was refused at 08:09:04Z, and the run stopped having spent 166 of its 400
# minutes — 234 minutes and the one queued item unspent. The branch marker names the item, the patch is the record,
# so nothing the refusal protects is in the tree any more: the run discards it and starts its next item.
case_run_theStartAfterTheRunsOwnEndedChildIsNotRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out reason f tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The first item's child writes, then outlasts the 2 s cap, so the run ends it and its work is what the tree
  # carries when the second item's start is refused. The second item's child works and ends by itself, which is
  # the start the run lost.
  stub_per_item_worker "$d" 'VERDICT: PASS' 'VERDICT: PASS' '
    if [ "$n" -eq 1 ]; then
      printf "half-applied\n" > half-applied.txt
      sleep 30
    else
      printf "the second item works\n" > second-item.txt
    fi'
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  f=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$f")
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work the cap-ended child left was not kept as a patch"
  assert_contains "$(cat "$patch")" "half-applied.txt" "the patch still carries the dirt the run discarded"
  assert_eq "2" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the item after the cap-ended one starts, so one item's cap no longer ends its run: $out"
  assert_contains "$out" "the work #21 left" "the run says which item's work it discards, and where the record is"
  [ ! -f "$tree/half-applied.txt" ] || fail "the recorded dirt was not discarded, so the next start is refused"
  assert_eq "" "$(git -C "$tree" status --porcelain)" "and the run leaves a tree the next start accepts"
  assert_not_contains "$reason" "the worktree is not clean" "the stop is a count of items, not the tree: $reason"
  assert_contains "$reason" "item cap reached (2/2)" "and both items were worked: $reason"
}
# The retry a discard allows is a start of its own, so it can be refused for something else entirely — and that
# refusal is the one a reader needs. Found in this change's first review round (#664, round 2): `start-item`'s line
# was printed and then dropped, so a retry refused for its branch was reported as "the worktree is not clean — the
# leftovers are #21's … : " with an empty list of files, on a tree the run had just cleaned itself, and the item's
# record said the same. The reason recorded is the retry's, and the record the discard relied on is not replaced.
case_run_aRetriedStartStopsWithItsOwnReason() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/loop/state.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out reason tree patch
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  conf="$d/loop.conf"
  conf_with_child_cap 2 "$conf"
  grep -qx 'LOOP_CHILD_MAX_SECONDS=2' "$conf" || fail "this case could not shorten the child cap in loop.conf"
  # The first child writes dirt, then a finished-looking attempt of the *second* item on that item's own branch, and
  # then outlasts the cap. The second item's first start is refused for the dirt; the discard clears it; the retry is
  # refused for the branch the first child made — a reason the dirt arm must not speak for.
  stub_per_item_worker "$d" 'VERDICT: PASS' 'VERDICT: PASS' "
    if [ \"\$n\" -eq 1 ]; then
      printf 'half-applied\n' > half-applied.txt
      current=\$(git rev-parse --abbrev-ref HEAD)
      git switch -q -c fix/issue-22-a-bug
      mkdir -p openspec/changes/archive/2026-01-01-fix-a-bug
      printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-a-bug/proposal.md
      git add openspec/changes/archive/2026-01-01-fix-a-bug
      git -c user.name=case -c user.email=case@example.invalid commit -q -m 'fix: a bug (#22)'
      git switch -q \"\$current\"
      sleep 30
    fi"
  tree="$p/.pi/worktrees/loop"
  export LOOP_CONF="$conf"
  out=$(run_loop "$p" --items 2 --minutes 90 --review off 2>&1)
  reason=$(jq -r '.run.stop.reason // ""' "$(state_file "$p")")
  patch="$p/.pi/issue-loop/items/21/leftover-from-killed-run.patch"
  [ -f "$patch" ] || fail "the work the cap-ended child left was not kept as a patch"
  assert_contains "$(cat "$patch")" "half-applied.txt" \
    "the record the discard relied on is still the one the cap left, not a header over a tree that was discarded"
  assert_contains "$reason" "carries commits the base does not" \
    "the stop reason is the refusal the retry answered with: $reason"
  assert_not_contains "$reason" "the worktree is not clean" \
    "and not the dirt it was retried over, which the run itself removed: $reason"
  assert_not_contains "$reason" "the leftovers are #21's" "so it does not speak for another item's tree either: $reason"
  assert_eq "1" "$(grep -c '^prompt: worker-prompt.md$' "$PI_STUB_LOG" || true)" \
    "the second item never started, so its refusal is not recorded as work: $out"
  assert_eq "" "$(git -C "$tree" status --porcelain)" "the tree the run discarded is the one it leaves behind"
}
case_run_aSkipClearsTheInProgressMark() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the fixture condition no longer holds\nLOOP-RED-TEST: none — no case can fail on HEAD')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is a skip"
  assert_contains "$(cat "$GH_STUB_RECORD")" "--remove-label agent/in-progress" \
    "a skipped item does not keep the in-progress mark"
  assert_contains "$(cat "$GH_STUB_RECORD")" "status/on-hold" "and the verdict's own status is applied"
  # The hold must be readable from the item (#192): a state a reader cannot account for is the defect.
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" \
    "the skip posts exactly one comment, naming why the item is held"
  assert_contains "$(grep 'issue comment' "$GH_STUB_RECORD" || true)" "the fixture condition no longer holds" \
    "and the comment carries the worker's own root cause"
}
# A `stale` skip is the one verdict that says nothing is left to do, and it carries no measurement and no review:
# the run parked it as a bare hold, and the pre-screen then reports the item as held — neither work nor a
# decision — for good (issue #682, measured on #147, 2026-10-27T17:11:06Z). A stale claim leaves one two-way
# choice, so the item must carry it and the decision label that makes it visible to the queue.
case_run_staleSkipAsksItsQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/labels.sh tools/pi-child-events.sh tools/tooling.json
  local d p out log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the cited guard is already in the tree\nLOOP-RED-TEST: none — the claim no longer holds on HEAD')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  log=$(cat "$d/gh.log")
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still a skip"
  assert_contains "$log" "--add-label agent/needs-decision" \
    "a stale skip leaves a decision, not a bare hold nobody can answer"
  assert_contains "$log" "status/on-hold" "with the state that holds it"
  assert_eq "1" "$(grep -c 'issue comment' "$d/gh.log" || true)" "exactly one comment carries the reason and the question"
  assert_contains "$(grep 'issue comment' "$d/gh.log" || true)" "the cited guard is already in the tree" \
    "the comment names the worker's own root cause"
  assert_contains "$(grep 'issue comment' "$d/gh.log" || true)" "**The decision:**" \
    "and states the choice a person answers"
  assert_not_contains "$log" "issue close" "nothing is closed: a stale skip carries no measurement to close on"
}
# The worker's own question is the one the item carries: a stale skip that states its fork must not get the run's
# fallback sentence beside it, exactly as a block with a reviewer decision does not (issues #194, #225).
case_run_staleSkipKeepsTheWorkersQuestion() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the cited guard is already in the tree\nLOOP-RED-TEST: none — the claim no longer holds on HEAD\nLOOP-DECISION: retire #21, or re-diagnose it against the newer guard | recommended: retire it')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_contains "$(cat "$d/gh.log")" "recommended: retire it" "the comment carries the worker's question"
  assert_not_contains "$(cat "$d/gh.log")" "retire the item as stale, or re-diagnose it —" \
    "and not the run's own question beside it"
}
# The report's `skipped:` line prints the item's note, and the skip arm wrote the constant `skipped by the worker`
# into that note on every skip it took — so the one account a caller gets named no reason, while the child's own
# sentence travelled in the same record's rootCause (issue #854). Measured on the run of 2026-11-11T11:37:08Z,
# whose report read `#838 too-wide (skipped by the worker)` and `#844 stale (skipped by the worker)` over two
# children that had written a paragraph each — #838's as `LOOP-ROOT-CAUSE`, which is the field this case reads, and
# #844's inside `LOOP-DECISION` prose, which no field of the record holds — so 441 s and 5.2 Mtok of that run had to
# be re-opened by hand to answer `decide #838` and `decide #844`.
case_run_aSkipPrintsTheReasonTheChildGave() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  local d p out reason
  # the shape the report printed with no reason at all
  reason="one item of 35 tasks, a new Gradle module and 20 case names would have to land together"
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: too-wide\nLOOP-ROOT-CAUSE: %s\nLOOP-RED-TEST: none — nothing was reached' "$reason")" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is still a skip"
  assert_eq "$reason" "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "the note is the child's own sentence, not the constant the skip arm wrote"
  assert_contains "$out" "skipped: #21 too-wide ($reason)" "the report's skipped line prints it"
  assert_not_contains "$out" "skipped by the worker" \
    "and not the constant beside the same record's root cause"

  # the shape this change leaves alone: a child that gave no reason
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: too-wide\nLOOP-RED-TEST: none — nothing was reached')" 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run failed: $out"
  assert_eq "skipped by the worker" "$(jq -r '.items[0].note' "$(state_file "$p")")" \
    "a child that gives no reason leaves the note the base wrote"
  assert_contains "$out" "skipped: #21 too-wide (skipped by the worker)" \
    "so the line names the constant rather than an empty parenthesis"
}
# The state is the only thing a person can open after a run was killed, and it named neither the item nor the
# change in flight: `state.sh start` — the one writer of `.current` — had no call site in `run.sh`, so every
# phase step recorded `issue: 0` and a state kept from a killed run carried `{"phase":"A"}` and nothing else.
# Measured 2026-10-22: the run started at 18:46 was killed at 19:19 while #249's round-2 reviewer was answering,
# and the kept `runs/2026-10-22T16:46:21Z.json` says `current: {"phase":"A"}` — the item was recoverable only
# from the worktree's branch marker, a file the state does not point at (issue #263). The case reads the state
# *while the child is blocked*, which is the state a killed run leaves behind, and again once the item ended.
case_run_stateNamesTheItemInProgress() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p sf fifo pid i
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  sf=$(state_file "$p")
  fifo="$d/wait.fifo"; mkfifo "$fifo"
  set -m
  ( export PI_STUB_WAIT="$fifo"
    run_loop "$p" --items 1 --minutes 90 --review off > "$d/out" 2>&1 ) &
  pid=$!
  set +m
  wait_for_stub_child "$fifo.ready" || true
  if [ ! -e "$fifo.ready" ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the stub child never started, so there is no item in flight to read the state about"
  fi
  # The case holds the fifo's writer side, so releasing a child never blocks and never leaves a writer behind.
  exec 8<> "$fifo"
  assert_eq "21" "$(jq -r '.current.issue' "$sf" 2>/dev/null)" \
    "the state names the item while it is being worked"
  assert_eq "A" "$(jq -r '.current.phase' "$sf" 2>/dev/null)" "and the phase the run last recorded"
  assert_contains "$(run_state "$p" show 2>&1 | head -1)" "#21" \
    "the live view the run's own header names reads the same mark"
  printf 'go\n' >&8; exec 8>&-
  wait "$pid" || fail "the run itself failed"
  assert_eq "null" "$(jq -r '.current' "$sf")" "the mark comes off the state when the item ends"
  assert_eq "21" "$(jq -r '[.steps[].issue] | unique | .[0]' "$sf")" \
    "every step the run recorded names the item it was taken for"
  assert_eq "1" "$(jq -r '[.steps[].issue] | unique | length' "$sf")" \
    "no step is recorded against issue 0"
}
case_run_claimedGateWithoutEvidenceIsBlocked() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the change is archived and complete, but the gate's tally directory holds no XML to look at
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo/evidence
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    printf 'the evidence the change cites\n' > openspec/changes/archive/2026-01-01-fix-demo/evidence/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "a gate claim with no evidence is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "the gate's tally directory holds no XML" "the reason names what the run looked for"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is not closed"
}
# The run's gate column is the item's own gate result (issue #849). A reading that counts every XML under any
# `test-results` path counts the *tree*, not a gate: this repository tracks 24 such files before any item runs — an
# archived change's `evidence/module-test-results/` and the gate-timings fixtures — so `head -20` made the column the
# constant 20 and the arm that refuses a gate claim carrying no evidence (`tools/loop/run.sh`, the no-evidence arm)
# could not fire in this repository at all (measured 2026-11-11 in this change's own worktree: `find . -path
# '*test-results*' -name '*.xml' | wc -l` = 24, of which `git ls-files` counts 24). The tally an item's gate wrote is
# the one directory the profile names for it, `LOOP_GATE_TALLY_DIR`, which the worker's own start clears (issue #253)
# and which the gate clears once more before it writes (issue #848) — so what that directory holds when the item's
# children have ended is this item's gate and nothing else.
#
# An item that ran no gate is the pair this column has to keep apart (the owner's decision recorded on the item at
# 2026-11-11T19:18:12Z): a report that *claims* a gate over a directory holding no XML is blocked by the no-evidence
# arm (`run#claimedGateWithoutEvidenceIsBlocked`), while one that claims no gate at all records the absence as absent —
# an empty field, not `0 xml` — and `tools/loop/report.sh` reads an empty field as the gate result it has to ask for,
# so the item appears on the report's "re-run the gate for #N" line.
case_run_theGateColumnNamesThisItemsGateResult() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p run_log out actions
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # The evidence a checkout of this repository carries before the item ran: an archived change's own directory,
  # tracked, whose path is a `*test-results*` match and which no child of the item wrote.
  mkdir -p "$p/openspec/changes/archive/2026-01-01-fix-earlier/evidence/module-test-results"
  printf 'archived\n' > "$p/openspec/changes/archive/2026-01-01-fix-earlier/proposal.md"
  printf '<?xml version="1.0"?>\n<testsuite name="earlier" tests="21" failures="21"></testsuite>\n' \
    > "$p/openspec/changes/archive/2026-01-01-fix-earlier/evidence/module-test-results/TEST-earlier.xml"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" -c user.email=selftest@example.invalid -c user.name=selftest \
    commit -qm 'the evidence an earlier item archived' >/dev/null 2>&1 ||
    fail "could not commit the evidence an earlier item left"
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    # The first item claims no gate and leaves no tally in that directory: the ungated shape a run records as an
    # absence. The second one leaves its own tally there and claims a gate.
    if [ "$n" -eq 1 ]; then
      printf "LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: stale\nLOOP-ROOT-CAUSE: the claim no longer holds in the tree\nLOOP-RED-TEST: none — nothing was reached\nLOOP-DECISION: retire the item as stale, or re-diagnose it?\n" \
        > "$PI_STUB_REPORT_WORKER"
    else
      # The gated item writes its own report back, because the child prints the file this action just read: an item
      # that answers for itself, with a gate line beside its change.
      printf "LOOP-VERDICT: closed\nLOOP-CHANGE: fix-demo\nLOOP-ROOT-CAUSE: the fixture has exactly one cause\nLOOP-RED-TEST: Demo#case fails on HEAD — XML tests=1 failures=1 (2026-01-01T00:00:00Z)\nLOOP-GATE: tests=1 failures=0 (fixture)\n" \
        > "$PI_STUB_REPORT_WORKER"
      change="openspec/changes/archive/2026-01-01-fix-item$n"
      mkdir -p "$change/evidence"
      printf "archived\n" > "$change/proposal.md"
      printf "the evidence the change cites\n" > "$change/evidence/TEST-demo.xml"
      printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
      mkdir -p app/build/test-results/loop-gate
      printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    fi
  '
  run_log="$d/run.txt"
  run_loop "$p" --items 2 --minutes 90 --review on >"$run_log" 2>&1 ||
    fail "the run itself failed: $(cat "$run_log")"
  assert_contains "$(cat "$run_log")" "read — 0 XML in the gate's tally directory" \
    "the column reads the tally directory, so an item that ran no gate reads none"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "an item that claimed no gate and left no tally is not blocked on a file that stood before it"
  assert_eq "" "$(jq -r '.items[0].metrics.gate // ""' "$(state_file "$p")")" \
    "and its record carries no gate result rather than the count of a file the item never wrote"
  assert_contains "$(cat "$run_log")" "read — 1 XML in the gate's tally directory" \
    "an item whose own gate wrote one tally reads one, over a tree that carries another"
  assert_eq "closed" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" \
    "and that item closes on the tally its own gate wrote"
  assert_contains "$(cat "$d/gh.log")" "app/build/test-results/loop-gate/TEST-demo.xml" \
    "the closure names the tally its own gate wrote as its evidence"
  # The empty field is what the report reads, and since #881 it reads it beside the change the item recorded: an item
  # that claimed no gate and left no tally is `skipped` with no change, so the report asks for no gate of it — the line
  # #21 carried here until #881 named a gate that could not exist (`run#aSkipIsNoGateToRerun` is the arm's own case).
  # The second item's record carries a gate result, so it is not named either (issue #827).
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "the skipped item recorded no change, so no gate of it is asked for (issue #881)"
  assert_not_contains "$actions" "re-run the gate for #22" \
    "and the item whose record carries a gate result is not named"
}
# A gate is asked for only of an item that recorded a change (issue #881). The arm took every item whose record
# carries no gate result, and a `skipped` item is one of those by construction: the skip arm records no `--change`
# (`tools/loop/run.sh`, the `--result skipped` record), while the closed arm carries one and the blocked arm usually
# does — 46 blocked items (90 records) of the 158 states in `.pi/issue-loop/runs/` hold an empty `change` beside an
# empty `gate`. So a
# worker that answered at the eligibility gate — nothing planned, nothing changed, no red test — was handed back a
# gate to re-run, which is work that cannot exist. Measured on the run of 2026-11-13T05:47:11Z: #860
# (`skipped/needs-decision`), #706 (`skipped/too-wide`) and #861 (`skipped/needs-diagnosis`) each carried an empty
# `metrics.gate` and an empty `change` — the arm's own selection takes all three.
# The arm's other half is kept, and is asserted here: an item that recorded a change and no gate result is still
# named, because its gate is owed.
case_run_aSkipIsNoGateToRerun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out actions
  d=$(scratch); p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' \
    | run_state "$p" queue >/dev/null
  # #21 and #23 ended before any change existed: the worker answered at the eligibility gate, and that arm records no
  # change — the shape every skip of the measured run carries.
  run_state "$p" done 21 --result skipped --verdict needs-decision \
    --note "the item names a fork the recorded decision does not settle" >/dev/null ||
    fail "the state refused a skipped item"
  run_state "$p" done 23 --result skipped --verdict too-wide \
    --note "the item names two capabilities" >/dev/null ||
    fail "the state refused a second skipped item"
  # #22 reached a change and recorded no gate result: the gate result a caller is owed.
  run_state "$p" done 22 --result blocked --verdict blocked --change fix-demo \
    --note "the gate child left no tally" >/dev/null ||
    fail "the state refused a blocked item that carries a change"
  out=$(run_report "$p") || fail "the report failed"
  actions=$(actions_block "$out")
  assert_not_contains "$actions" "re-run the gate for #21" \
    "an item skipped before any change is asked for no gate — the gate such a line names cannot exist"
  assert_not_contains "$actions" "re-run the gate for #23" \
    "and the second skip is not named either, whichever verdict it carries"
  assert_contains "$actions" "re-run the gate for #22" \
    "while an item that recorded a change and no gate result is still named: $actions"
  assert_contains "$actions" "items/22/worker-report.md" \
    "and the line still hands the caller the transcript to read: $actions"
}
case_run_citedEvidenceMustTravelWithTheChange() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  # the gate ran and left its tally in the tally directory, but the change carries no evidence of its own
  cat > "$d/worker-action.sh" <<'ACTION'
case "$1" in
  worker*)
    mkdir -p openspec/changes/archive/2026-01-01-fix-demo
    printf 'archived\n' > openspec/changes/archive/2026-01-01-fix-demo/proposal.md
    mkdir -p app/build/test-results/loop-gate
    printf '<testsuite tests="1" failures="0"></testsuite>\n' > app/build/test-results/loop-gate/TEST-demo.xml
    printf 'the fix\n' > demo-fix.txt
    ;;
esac
ACTION
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "evidence that does not travel with the change is blocked"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "carries no evidence" "the reason names the missing half"
}
case_run_needsDecisionIsEscalatedWithTheWork() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p skip_report log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  skip_report=$(printf 'LOOP-VERDICT: skipped\nLOOP-SKIP-VERDICT: needs-decision\nLOOP-ROOT-CAUSE: two mechanisms explain the symptom\nLOOP-RED-TEST: Demo#case was never reached')
  stub_write "$d" "$skip_report" 'VERDICT: PASS'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "skipped" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item is a skip, not a failure"
  assert_eq "needs-decision" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "its verdict asks for a decision"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the item is marked as awaiting a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "1" "$(grep -c 'issue comment' "$GH_STUB_RECORD" || true)" "the work already done is named in one comment"
  assert_contains "$log" "two mechanisms explain the symptom" "the comment carries the root cause"
  assert_contains "$log" "fix/issue-21-" "and the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
case_run_noGateStillRuns() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf
  d=$(scratch); p=$(new_project)
  # a project with no build system: the phases still run, and the report says the gate was skipped
  conf="$d/loop.conf"
  sed -e 's|^LOOP_GATE_CMD=.*|LOOP_GATE_CMD=""|' "$LOOP_CONF" > "$conf"
  export LOOP_CONF="$conf"
  run_one_item "$p" "$d" >/dev/null || fail "a project with no gate could not run"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the item completed"
  assert_eq "yes" "$(jq -r '.items[0].metrics.closed' "$(state_file "$p")")" "and closed"
  assert_eq "skipped (no gate configured)" "$(jq -r '.items[0].metrics.gate' "$(state_file "$p")")" \
    "the report says the gate was skipped rather than inventing a tally"
}
case_run_dryRunTouchesNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/state.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  out=$(run_loop "$p" --dry-run --items 1 --minutes 90 2>&1); status=$?
  assert_eq "0" "$status" "a dry run is not a failure"
  assert_contains "$out" "dry run" "the output says what it was"
  assert_contains "$out" "rank 1" "and it reports the queue it would work"
  [ ! -d "$p/.pi/worktrees/loop" ] || fail "a dry run created the worktree"
  assert_eq "" "$(cat "$GH_STUB_RECORD" 2>/dev/null || true)" "a dry run wrote no label"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "a dry run started no agent process"
  [ -f "$(state_file "$p")" ] || fail "a dry run did not record the run it would make"

  # an existing worktree is neither created nor removed by a dry run
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "could not create the existing worktree"
  run_loop "$p" --dry-run --items 1 --minutes 90 >/dev/null 2>&1 || true
  [ -d "$p/.pi/worktrees/loop" ] || fail "the dry run removed an existing worktree"
}
case_run_reviewRoundsCapAtTwo() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change cites a gate tally no command in its record produced
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "two failed rounds block the item"
  assert_eq "refused" "$(jq -r '.items[0].stopReason' "$(state_file "$p")")" \
    "and the record names the refusing round as the mechanism that stopped it (issue #280)"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$(state_file "$p")")" "the rounds are counted"
  assert_contains "$(jq -r '.items[0].note' "$(state_file "$p")")" "last review round" "the reason names the round"
  assert_eq "6" "$(grep -c '^invocation' "$PI_STUB_LOG")" "two workers, their two tails and two reviewers"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the item is escalated to a decision"
  assert_contains "$log" "status/on-hold" "and put on hold"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
# The round budget was the literal `2` in the loop, so a project that reviews harder could not raise it and a
# reviewer that asked only for corrections still ended the run's work on the item (#187). The refusal below names the
# line it refuses, because a round is bought by a report that named a finding (issue #1085): the budget is read on a
# refusal that a round would actually follow.
case_run_reviewBudgetIsARecordedValue() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: `tasks.md:2.1` marks the scenario done and names no case for it
LOOP-BLOCKING: 1
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on --max-review-rounds 3 >/dev/null 2>&1 ||
    fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the run takes the rounds it was budgeted"
  assert_eq "3" "$(jq -r '.run.maxReviewRounds' "$f")" "and records the budget it was given"
  assert_contains "$(run_report "$p")" "review rounds 3" "the report states it beside the other budgets"
}
# The worker prompt is composed once per item and re-sent with **every turn**, so its size is not paid once: the
# 32 580 B a run rendered for every item was about 11.6 k of the 15 649 tok a turn was charged — near a quarter of the
# loop's spend — and nothing recorded the number, so a prompt that grew was paid silently at every turn of every item
# (issue #1082). The bound is a recorded value like the round budget (`run#reviewBudgetIsARecordedValue`): the
# configuration records it, the state and the report carry it, the rendered prompt is read against it, and a project
# that records a lower one gets a line naming both numbers in the run's own text.
case_run_theWorkerPromptFitsItsBudget() {
  # files: tools/loop/prompts/ tools/loop/loop.conf tools/loop/run.sh tools/loop/child.sh tools/loop/state.sh tools/loop/report.sh tools/loop/events.tsv tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local d p p2 prompt reference heading bound bytes out conf
  d=$(scratch); p=$(new_project)
  # The bound is read out of the configuration and never typed here, so a key that moves is a red case rather than a
  # number this case keeps a second copy of.
  bound=$(sed -n 's/^LOOP_WORKER_PROMPT_MAX_BYTES=\([0-9][0-9]*\)$/\1/p' "$LOOP_ENGINE/loop.conf" | tail -1)
  [ -n "$bound" ] ||
    fail "loop.conf records no LOOP_WORKER_PROMPT_MAX_BYTES — the size every turn of an item re-sends has no bound to be read against"
  run_one_item "$p" "$d" --review off >/dev/null || fail "the run failed"
  prompt="$p/.pi/issue-loop/items/21/worker-prompt.md"
  [ -f "$prompt" ] || fail "the worker prompt was not rendered"
  bytes=$(stat -c %s "$prompt")
  [ "$bytes" -le "$bound" ] ||
    fail "the composed worker prompt is $bytes B, over the recorded bound of $bound B (LOOP_WORKER_PROMPT_MAX_BYTES), and every turn of the item re-sends it"
  # What the prompt does not carry is one file it names, rendered beside it: a turn re-reads the prompt alone, and the
  # long form is consulted once, when the question arises (issue #1082).
  reference="$p/.pi/issue-loop/items/21/worker-reference.md"
  [ -f "$reference" ] || fail "no reference file was rendered beside the worker prompt"
  assert_contains "$(cat "$prompt")" "$reference" "the prompt names the file that carries what it does not"
  # …and the move is a move: each block the prompt used to carry whole is still stated in the file it names, so no rule
  # the child must obey is stated in neither file.
  local heading
  for heading in '## Where the project' '## What your own shell and tools refuse' '## One call per measurement'; do
    assert_contains "$(cat "$reference")" "$heading" "the file the prompt names states the block: $heading"
  done
  # A prompt over the bound is a line in the round's own text, not a silence: a project that records a bound under
  # the prompt it is about to render gets the measurement and the bound on one line of the run's own output. The
  # lowered configuration is the run's (`LOOP_CONF`), which is the seam the run honours; `state.sh` is handed the
  # tree's own configuration (`export -n LOOP_CONF`, run.sh), so the recorded number is the first run's, asserted below.
  p2=$(new_project)
  conf="$d/lower.conf"
  sed 's/^LOOP_WORKER_PROMPT_MAX_BYTES=.*/LOOP_WORKER_PROMPT_MAX_BYTES=1000/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  grep -qx 'LOOP_WORKER_PROMPT_MAX_BYTES=1000' "$conf" ||
    fail "this case could not lower the bound in loop.conf"
  out=$( export LOOP_CONF="$conf"; run_one_item "$p2" "$d" --review off 2>&1 ) || fail "the run failed"
  assert_contains "$out" "over the recorded bound 1000" \
    "a prompt over the recorded bound is named in the run's own text, with the bound it crossed: $out"
  assert_contains "$out" "LOOP_WORKER_PROMPT_MAX_BYTES" "and the line names the key that records it: $out"
  # …and the bound is a recorded value, not advice: the state of a run names the number it read, and the report
  # prints it beside the other bounds its figures are read with (issue #815).
  assert_eq "$bound" "$(run_state "$p" get run.workerPromptMaxBytes)" \
    "the record names the bound the composed prompt is read against"
  assert_contains "$(run_report "$p")" "worker prompt $bound" \
    "and the report states it beside the other bounds"
}
# Zero rounds is not a cheap review: the item would be blocked on a round that never ran, and the branch would
# carry a `review-failed-round-0` that refuses it for ever (review of #187).
case_run_aZeroRoundBudgetIsRefused() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out status
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  out=$(run_loop "$p" --items 1 --minutes 90 --review on --max-review-rounds 0 2>&1); status=$?
  assert_eq "2" "$status" "a zero round budget is a usage error"
  assert_contains "$out" "run: --max-review-rounds must be a positive integer" "and the run itself says what it wants"
  [ ! -f "$(state_file "$p")" ] || fail "the run wrote state before refusing"
}
# A report whose findings are strictly subtractive needs no new claim, case or assertion — one worker pass can
# answer it — so a corrective refusal at the cap earns exactly one more round, and a second refusal blocks
# (#187). The extension is `LOOP-CORRECTIONS-ONLY: yes` in the reviewer's report, which the prompt asks for.
case_run_aCorrectiveRefusalEarnsOneMoreRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the demo scenario names no case
LOOP-BLOCKING: 1
LOOP-CORRECTIONS-ONLY: yes
LOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" \
    "a corrective refusal earns the third round"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and a third refusal still blocks the item"
}
# What the round a corrective refusal buys is handed (#245; the decision recorded on the item, option 3). The
# round exists to decide whether the refusing round's findings were answered, and the reading surface that
# answers it is the correction alone — `git diff <the refused round's HEAD>..HEAD` — plus the refusing report,
# not the whole change the earlier rounds already graded (#204's 435 KB / 9 935-line diff at a smaller scale).
# The assertions are the absences that make it so: the round-3 diff carries the correction's hunk and not the
# line it replaced, and the round-3 prompt carries the finding the round exists to decide.
case_run_aCorrectiveRoundIsHandedTheCorrections() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f diff prompt first
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # Rounds 1 and 2 refuse, and round 2 states that every finding is subtractive, so the run buys a third round;
  # that round accepts the corrections.
  printf 'BLOCKING: the demo scenario names no case\nLOOP-BLOCKING: 1\nLOOP-CORRECTIONS-ONLY: yes\nLOOP-DECISION: merge as it stands, apply the corrections, or abandon it | recommended: apply the corrections\nVERDICT: FAIL\n' \
    > "$d/reviewer-fail.txt"
  printf 'LOOP-BLOCKING: 0\nVERDICT: PASS\n' > "$d/reviewer-pass.txt"
  # `the first pass` is what round 2 leaves in the file; `the correction` is what round 3 replaces it with. The
  # two correction passes carry the same prompt name (`worker-prompt-round2.md`), so the marker that tells them
  # apart lives in `build/`, which is gitignored and therefore in neither diff. The stubs' paths are expanded
  # here, at write time, and only the runtime's own `$1` and `$PI_STUB_REPORT_REVIEWER` reach the action.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' "case \"\$1\" in
  worker-prompt-round2.md)
    if [ -e build/correction-seen ]; then
      printf \"the fix\\nthe first pass\\nthe correction\\n\" > demo-fix.txt
    else
      printf \"the fix\\nthe first pass\\n\" > demo-fix.txt
      mkdir -p build && : > build/correction-seen
    fi
    ;;
esac
case \"\$1\" in
  reviewer-prompt-1.md|reviewer-prompt-2.md) cp \"$d/reviewer-fail.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
  reviewer-prompt-3.md) cp \"$d/reviewer-pass.txt\" \"\$PI_STUB_REPORT_REVIEWER\" ;;
esac"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "3" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "the corrective refusal bought the third round"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "and the round that answered the findings closes the item"
  # The round before the extension is the whole change, so the difference the next round's diff shows is the
  # extension's alone.
  diff="$p/.pi/issue-loop/items/21/review-2.diff"
  [ -f "$diff" ] || fail "the second round was handed no diff"
  assert_contains "$(cat "$diff")" "the first pass" "the round at the cap reads the change"
  # …and the round the refusal bought is the correction round alone.
  diff="$p/.pi/issue-loop/items/21/review-3.diff"
  [ -f "$diff" ] || fail "the round the corrective refusal bought was handed no diff"
  assert_contains "$(cat "$diff")" "+the correction" "the extra round reads the corrections"
  assert_not_contains "$(cat "$diff")" "+the first pass" \
    "and not the line the corrections replaced, which the refusing round already graded — as context it may sit beside the hunk, as a change it may not"
  # …and what it must decide travels with it: the refusing round's finding, quoted in the prompt.
  prompt="$p/.pi/issue-loop/items/21/reviewer-prompt-3.md"
  [ -f "$prompt" ] || fail "the extra round's prompt was not rendered"
  assert_contains "$(cat "$prompt")" "the demo scenario names no case" \
    "the prompt carries the finding the round exists to decide"
  assert_contains "$(cat "$prompt")" "reviewer-report-2.md" "and names the report it came from"
  assert_contains "$(cat "$prompt")" "the correction round alone" "and says what the diff is"
  # …and the section's own placeholders are rendered, not literal: `loop_render` substitutes one pair at a time on
  # the accumulated template, so a section carrying `{{DIFF_PATH}}` that is inserted *after* that pair hands the
  # reviewer a file called `{{DIFF_PATH}}` — the defect this assertion exists to catch (item #245's round-1 review).
  assert_contains "$(cat "$prompt")" "review-3.diff" "and names the diff it was handed"
  assert_not_contains "$(cat "$prompt")" "{{" "every placeholder in the correction section is substituted"
  # The earlier rounds are unchanged: the narrowing is the extra round's, not every round's.
  first="$p/.pi/issue-loop/items/21/reviewer-prompt-1.md"
  [ -f "$first" ] || fail "the first round's prompt was not rendered"
  assert_not_contains "$(cat "$first")" "the correction round alone" \
    "a first round is handed the change, not a correction range"
  assert_contains "$(cat "$first")" "review-1.diff" "and it names its own diff"
  assert_not_contains "$(cat "$first")" "{{" "and every placeholder in it is substituted too"
  # …and the round-2 worker the refusal bought (item #800's round-1 review): the prompt is rendered from
  # `prompts/worker.md` a second time, at a site of its own, and `loop_render` substitutes only the pairs it is
  # handed — so a pair that site forgets is a literal `{{SCRATCH_DIR}}` handed to a child that was told to write
  # there rather than in the change root.
  rework="$p/.pi/issue-loop/items/21/worker-prompt-round2.md"
  [ -f "$rework" ] || fail "the rework worker was started with no prompt"
  assert_not_contains "$(cat "$rework")" "{{" "every placeholder in the round-2 worker's prompt is substituted"
  assert_contains "$(cat "$rework")" "items/21/scratch" \
    "and the scratch directory it may write in is the path the run created, not a literal"
}
# A refusal is a refusal only when something the change depends on is contradicted. A report that grades every
# finding as a note and counts zero blocking findings is a pass whose notes are recorded: the item closes, one
# round was spent, and the notes travel to the item instead of buying a second reviewer process (#205). The
# report also asks for corrections, which is the shape of a refusal: there is none here, so no round is bought.
case_run_aZeroBlockingRefusalClosesWithItsNotes() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f notes log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: none — no scenario is left unexercised and the gate tally is the one the run read
NOTE: the script calls the round budget round_cap while the design names it maxReviewRounds
NOTE: the tasks list cites the design section before the spec it belongs to
LOOP-BLOCKING: 0
LOOP-CORRECTIONS-ONLY: yes
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  assert_eq "done" "$(jq -r '.items[0].result' "$f")" "a refusal with no blocking finding does not block the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$f")" "it closes"
  assert_eq "1" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "and one review round was spent, though the report asked for corrections"
  [ ! -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] ||
    fail "a second reviewer round ran for a report with no blocking finding"
  assert_eq "3" "$(grep -c '^invocation' "$PI_STUB_LOG")" "exactly one worker phase (two children) and one reviewer process"
  notes=$(jq -r '.items[0].note' "$f")
  assert_contains "$notes" "round_cap while the design names it maxReviewRounds" "the state records the notes"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "issue comment 21" "the closure comment is posted"
  assert_contains "$log" "the tasks list cites the design section before the spec it belongs to" \
    "and the notes reach the item"
  assert_eq "1" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "the item is closed"
}
# The other half of the same line: a report that counts blocking findings refuses exactly as the loop has always
# refused — the change goes back for a second round, and a second refusal blocks the item (#205).
case_run_aBlockingRefusalStillTakesTheRoundTwoPath() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p f
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the scenario "the budget is arguments, not a prompt" has no asserting case
BLOCKING: the red case is quoted from a build directory the next run overwrites
LOOP-BLOCKING: 2
VERDICT: FAIL'
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  f=$(state_file "$p")
  [ -f "$p/.pi/issue-loop/items/21/reviewer-prompt-2.md" ] || fail "no second review round was taken"
  assert_eq "2" "$(jq -r '.items[0].metrics.reviewRounds' "$f")" "two rounds are taken"
  assert_eq "blocked" "$(jq -r '.items[0].result' "$f")" "and the second refusal blocks the item"
  assert_contains "$(jq -r '.items[0].note' "$f")" "last review round" "the reason names the round"
  assert_eq "6" "$(grep -c '^invocation' "$PI_STUB_LOG")" "two workers, their two tails and two reviewers"
  assert_eq "0" "$(grep -c 'issue close 21' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
