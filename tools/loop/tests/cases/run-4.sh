# run-4 — the `run#` group's bodies 74.. of the suite's cases, packed under the
# 1100-line bound (issue #1106). Bodies moved byte-identical from
# tools/loop/tests/loop-cases.sh in the order they stood there; the packing rule is stated
# beside LOOP_CASE_FILES in tools/loop/loop.conf.
# The run's own stop names one child — "the child could not start — the $last_child exited …" — and the clause it
# appends must be the reading taken around that child and no other (issue #991). The clause's default order prefers
# the change child's reading, which is right where the sentence names no child; here the sentence names the gate
# child, so a change child's earlier write must not stand under the words "while that child ran". Narrow arm: the
# tree is at the base, the answer carries no verdict line and the retry budget is spent — the gate child reaches it by
# rewinding the branch to the base it was handed, and writes a path of its own into the project's own tree first.
case_run_aStopThatNamesAChildReadsThatChildsOwnWrite() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p base sf reason conf
  d=$(scratch); p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  # Zero retries: this case is about the stop the shape earns, and the budgeted retry that would run the item again
  # first is the sibling `run#theRetryCapIsSpentAndTheRunStops`.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child makes the change and writes `demo-owned.txt` into the project's own tree; the gate child answers
  # nothing, rewinds the branch to the base it was handed and writes a path of its own there — a new name on each of
  # its attempts, because a phase that answered nothing is asked once more and a path the previous attempt already
  # wrote is no difference to the second attempt's own reading. Both readings are the run's own, and only the gate
  # child's is about the child the stop names.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in
       worker-prompt.md) printf 'stray\n' >> \"\$LOOP_CHILD_ROOT/demo-owned.txt\" ;;
       worker-gate*) n=\$(cat \"$d/gate-attempts\" 2>/dev/null || printf 0); n=\$((n + 1)); printf '%s\\n' \"\$n\" > \"$d/gate-attempts\";
                     printf 'late\n' >> \"\$LOOP_CHILD_ROOT/demo-gate-\$n.txt\"; git reset --hard $base >/dev/null 2>&1 ;;
     esac"
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  sf=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  assert_contains "$reason" "could not start" "the stop an empty tree with no verdict line earns"
  assert_contains "$reason" "the gate worker" "…whose sentence names the child that ran last"
  assert_contains "$reason" "demo-gate-" "and the clause appended to it is that child's own reading"
  assert_not_contains "$reason" "demo-owned.txt" \
    "never a reading taken around the change child, which is not the child the sentence speaks of"
}
# The other half of the same sentence (issue #991): a stop that names the last child carries a clause only when the
# reading it holds is that child's own. The change child wrote into the project's own tree and the gate child did not,
# so the difference the item carries was recorded around a child the stop does not name — under the words "while that
# child ran" there is nothing to say, and the stop keeps the sentence it wrote before the clause existed.
case_run_aStopWhoseChildWroteNothingGetsNoClause() {
  # files: tools/loop/tests/fixtures/ tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p base sf reason conf
  d=$(scratch); p=$(new_project)
  base=$(git -C "$p" rev-parse HEAD)
  conf="$d/loop.conf"
  sed -e 's/^LOOP_RETRY_MAX=.*/LOOP_RETRY_MAX=0/' "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change child writes into the project's own tree and commits its change; the gate child answers nothing and
  # rewinds the branch, and writes nothing outside the tree it stands in.
  stub_write "$d" "$STUB_CHANGE_REPORT" 'VERDICT: PASS' \
    "case \"\$1\" in
       worker-prompt.md) printf 'stray\n' >> \"\$LOOP_CHILD_ROOT/demo-owned.txt\" ;;
       worker-gate*) git reset --hard $base >/dev/null 2>&1 ;;
     esac"
  : > "$d/no-answer.txt"
  export PI_STUB_REPORT_GATE="$d/no-answer.txt"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"
  unset PI_STUB_REPORT_GATE
  sf=$(state_file "$p")
  reason=$(jq -r '.run.stop.reason // ""' "$sf")
  assert_contains "$reason" "could not start" "the stop the empty tree earns is still the one that is written"
  assert_contains "$reason" "the gate worker" "and it names the child that ran last"
  assert_not_contains "$reason" "caller's tree" "a child that wrote nothing outside its tree carries no clause"
  assert_not_contains "$reason" "demo-owned.txt" "…and never the change child's reading under that child's name"
}
case_run_childWriteOutsideTheWorktreeIsNoted() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out note kept
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  # The change records are gitignored, so the status reading every difference is taken from cannot show a write there
  # (issue #1099). The fixture ignores them the way the project does, so the round below can write one and the reading
  # still reports nothing.
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  git -C "$p" commit -qam 'fixture: the change records are gitignored' >/dev/null 2>&1 ||
    fail "could not commit the fixture's .gitignore"
  # The measured shape: another process wrote the project's own tree while a child ran, and took it back again
  # before the item landed. The run records the difference twice — the worker's write and the reviewer's
  # removal — and the item keeps the outcome its work earned, because a difference is not a verdict about the
  # child the run started (#274, #276, #285). The tail child writes a **different** path (issue #744): a file the
  # gate child already made dirty is no difference to the run's reading, which compares the set of paths, and the
  # second child's own write would go unrecorded.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'case "$1" in
       worker-prompt.md) printf "stray\n" >> "$LOOP_CHILD_ROOT/demo-owned.txt"
                         mkdir -p "$LOOP_CHILD_ROOT/openspec/changes/demo"
                         printf "the change\n" > "$LOOP_CHILD_ROOT/openspec/changes/demo/x.md" ;;
       worker-tail*) printf "tail\n" >> "$LOOP_CHILD_ROOT/demo-tail.txt" ;;
       reviewer*) rm -f "$LOOP_CHILD_ROOT/demo-owned.txt" "$LOOP_CHILD_ROOT/demo-tail.txt"; rm -rf "$LOOP_CHILD_ROOT/openspec/changes/demo" ;;
     esac'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a difference outside the worktree is recorded, not turned into a verdict about the item"
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the item closes on its own work"
  note=$(jq -r '[.steps[] | select(.name | startswith("outside-write")) | .note] | join(" | ")' "$(state_file "$p")")
  assert_contains "$note" "the project tree changed while this process ran" "the run records each difference it saw"
  assert_contains "$note" "demo-owned.txt" "and names the path that changed, so the note is answerable"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write")] | length' "$(state_file "$p")")" \
    "the worker's own difference is recorded, not only the round that followed it"
  # …and the tail child's own reading under a name of its own: two children are two readings, and the tail writes the
  # project's tree too (its arm is in this case's action), so a run that recorded only the last child would lose the
  # gate child's and one that recorded only the first would lose this one (issue #744).
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write-tail")] | length' "$(state_file "$p")")" \
    "and the tail child's own difference is recorded beside it"
  assert_eq "1" "$(jq -r '[.steps[] | select(.name == "outside-write-review-1")] | length' "$(state_file "$p")")" \
    "and the review round that ran during one is recorded under its own name"
  assert_contains "$out" "loop: note ·" "the difference is on the transcript a person tails, not only in the state"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" "LOOP-OUTSIDE-WRITE:" \
    "the child's own transcript carries it as a machine-readable line, not only the run's note"
  # …and the difference itself is kept, not only counted (issue #1092). A person facing a round that wrote the
  # project's own tree had the reading, the path and no diff: the four measured instances each cost the same repair,
  # re-derived by hand. The patch is `git apply`-able because the run's pre-flight refuses a dirty project tree.
  kept=$(find "$p/.pi/issue-loop/items" -path '*/outside-write/worker-prompt.patch' | head -1)
  [ -n "$kept" ] || fail "the difference a round leaves in the caller's own tree is kept as a patch of it"
  assert_contains "$(cat "$kept")" "+++ b/demo-owned.txt" "and the patch carries the path the round wrote"
  git -C "$p" apply --check "$kept" || fail "the kept patch applies to the tree the run started on"
  # …and the record directory is walked too (issue #1099): an ignored write is exactly the work a person cannot
  # re-derive from the tree, and the comparison's own reading never names it, so the patch has to carry it.
  assert_contains "$(cat "$kept")" "+++ b/openspec/changes/demo/x.md" \
    "the patch carries a write under the ignored change records, which no status reading could name"
  assert_not_contains "$note" "openspec/changes/demo" \
    "while the comparison records nothing for it, so carrying it decides nothing"
  assert_contains "$(cat "$(find "$p/.pi/issue-loop/items" -name 'worker-report.md' | head -1)")" "the difference is kept in" \
    "and the note the item carries names the file, so the reading leads to what it recorded"
  assert_contains "$out" "the difference is kept in" \
    "and the note the run records names the file too, not only the line the report carries"
  assert_eq "2" "$(find "$p/.pi/issue-loop/items" -path '*/outside-write/*.patch' | wc -l | tr -d ' ')" \
    "one patch per difference that left something to keep, and none for the round that took it back"
  assert_eq "1" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "and the item is closed"
}
# The landing step is where the run disagreed with its own rule (issue #862): a worker's write that the reading
# could not place is recorded and decides nothing (#704), so the merge onto the project's own tree has to record it
# too and land anyway. Issue #862's count over this loop's archive: 5 of 145 states carry `stopReason: unmergeable`,
# the oldest of them #229's, and what each refused was a path no child of the run had been tied to.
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
  # Nothing was attributed to the merge: the path is still the person's, uncommitted, in the tree it was written in.
  assert_eq "?? demo-owned.txt" "$(git -C "$p" status --porcelain -- demo-owned.txt)" \
    "the difference stays in the tree the owner left it in, and is in no commit of the merge"
  assert_contains "$(cat "$GH_STUB_RECORD")" "merged $branch" \
    "the closure's evidence names the merge, so the tracker's fixed-by claim carries what backs it"
}
# The arm that *produces* a refused landing, driven through the run's own merge attempt (issue #883). Both halves of
# the record were pinned at the ends and this one in between was not: `report#theRefusedLandingIsReadFromTheRecord`
# reads what `state.sh done --merge-refused-branch/--merge-refused-path` writes, and builds that record by calling
# `run_state done` itself — a record the run never wrote. `run.sh`'s `merge_committed_branch` records the branch at
# `:516` and the paths at `:520`, and `run.sh:4343` hands both to the state, and no case drove any of it, so the run
# could stop recording a refused landing and every case stayed green while the report printed a landing the run never
# saw.
#
# The difference the landing refuses is the one no reading of *this* item can see. A child that dirties the project's
# tree is a difference the run places in nothing of its own, and since #862 the landing is handed that reading and
# merges over it (`run#mergesOverADifferenceItCannotPlace`); a run that declared the tree exclusive, and one whose
# write a process of the child's own tree made, block the item at `run.sh:3657` with `outside-write` before the merge is
# asked (`run#strictOutsideWriteBlocksTheItem`). So the tree is dirtied by the first item of a two-item run, whose own
# landing merges over it: the second item's readings open on a tree that already carries the paths,
# `project_state_diff` of two equal readings is empty, no reading is handed to its landing, and `merge-item` refuses
# with every path it read.
case_run_doesNotCloseOnAMergeTheBaseCannotTake() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/worktree.sh tools/pi-child-events.sh tools/tooling.json
  local d p branch paths log
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_per_item_worker "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    change="openspec/changes/archive/2026-01-01-fix-item$n"
    mkdir -p "$change/evidence" app/build/test-results/loop-gate
    printf "archived\n" > "$change/proposal.md"
    printf "<testsuite tests=\"1\" failures=\"0\"></testsuite>\n" > app/build/test-results/loop-gate/TEST-demo.xml
    cp app/build/test-results/loop-gate/TEST-demo.xml "$change/evidence/TEST-demo.xml"
    printf "the fix for item %s\n" "$n" > "item$n-fix.txt"
    if [ "$n" -eq 1 ]; then
      printf "work in progress\n" > "$LOOP_CHILD_ROOT/uncommitted.txt"
      printf "left behind\n" > "$LOOP_CHILD_ROOT/left-behind.txt"
    fi'
  run_loop "$p" --items 2 --minutes 90 --review on >"$d/run.txt" 2>&1 ||
    fail "the run itself failed: $(tail -25 "$d/run.txt")"
  # The first item's landing merged over the difference it could not place, which is what leaves the paths standing in
  # the tree the second item works in: without the second clause there is nothing for the second landing to refuse.
  assert_eq "closed" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the first item closes over the difference the run placed in nothing of its own"
  assert_eq "?? uncommitted.txt" "$(git -C "$p" status --porcelain -- uncommitted.txt)" \
    "and the path it merged over is still uncommitted in the project's own tree"
  # The refusal the run reached, and the record it wrote from its own two values rather than from the note's prose.
  assert_eq "blocked" "$(jq -r '.items[1].result' "$(state_file "$p")")" \
    "a closure whose merge the base cannot take is blocked, not settled"
  assert_eq "unmergeable" "$(jq -r '.items[1].stopReason' "$(state_file "$p")")" \
    "and the record names the base's refusal as the mechanism that stopped it"
  branch=$(jq -r '.items[1].mergeRefused.branch // ""' "$(state_file "$p")")
  case "$branch" in
    fix/issue-22-*) ;;
    *) fail "the refused landing did not record the branch the run asked the merge for: '$branch'" ;;
  esac
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "$branch" \
    "the branch the record carries is the branch the block's own note names"
  paths=$(jq -r '.items[1].mergeRefused.paths // [] | .[]' "$(state_file "$p")")
  assert_contains "$paths" "?? uncommitted.txt" "the path the refusal named is recorded"
  assert_contains "$paths" "?? left-behind.txt" "every path it named, not the first"
  assert_eq "2" "$(jq -r '.items[1].mergeRefused.paths | length' "$(state_file "$p")")" \
    "and exactly the paths it printed after onto the base:, no more"
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "not clean" \
    "the reason names the tree the merge would have landed in"
  # A refused landing is not a landing: nothing of the item is in the base, and no merge is recorded beside the
  # refusal.
  assert_eq "" "$(jq -r '.items[1].merged.branch // ""' "$(state_file "$p")")" \
    "no merge is recorded for an item whose landing was refused"
  [ ! -f "$p/item2-fix.txt" ] || fail "the second item's fix reached the base although its merge was refused"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "0" "$(grep -c 'issue close 22' "$GH_STUB_RECORD" || true)" \
    "the item is not closed on a fix the base does not have"
  assert_contains "$log" "agent/needs-decision" "it is escalated instead"
  assert_contains "$log" "$branch" "and the escalation names the branch a person must merge"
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
# A swap file in the project tree is not a write the child made (issue #958): the outside-write comparison read every
# difference between two status readings, so an open editor's `*.swp` stopped an item — #950 ended `outside-write` after
# 61 minutes and 15.9 Mtok on `?? .mise.local.toml.swp`. The paths no child could have written are the loop's own
# configuration (`LOOP_WRITE_IGNORE`), and with them the strict run judges the tree as it did before the file appeared.
case_run_anEditorSwapFileIsNotAChildsWrite() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p note
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' '
    case "$1" in
      worker*) printf "swap\n" > "$LOOP_CHILD_ROOT/.mise.local.toml.swp"
               mkdir -p "$LOOP_CHILD_ROOT/newmodule/bin"
               printf "class\n" > "$LOOP_CHILD_ROOT/newmodule/bin/x.class" ;;
    esac'
  run_loop "$p" --items 1 --minutes 90 --review off --strict-outside-write yes >/dev/null 2>&1 ||
    fail "the run itself failed"
  note=$(jq -r '.items[0].note' "$(state_file "$p")")
  assert_eq "done" "$(jq -r '.items[0].result' "$(state_file "$p")")" \
    "a swap file in the project tree does not stop the item"
  assert_not_contains "$note" "outside the worktree" "and no difference is recorded for it: $note"
  assert_eq "class" "$(cat "$p/newmodule/bin/x.class" 2>/dev/null)" \
    "a build directory inside an untracked directory is read file by file, so the pattern sees it"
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
  # the first attempt archives a change but leaves no tally in the gate's directory, so the run blocks it — and the
  # branch it committed on stays behind (issue #170)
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
  assert_eq "blocked" "$(jq -r '.items[0].result' "$(state_file "$p")")" "the first attempt is blocked"
  branch=$(git -C "$p" branch --list 'fix/issue-21-*' --format='%(refname:short)')
  [ -n "$branch" ] || fail "the first attempt left no branch behind"
  git -C "$p" merge-base --is-ancestor "$(git -C "$p" rev-parse main)" "$branch" ||
    fail "the leftover branch carries no work, so this case is not exercising the refusal"

  # The next run's pre-screen can see the branch, so the item is a recorded decision before anything is
  # picked: no budget slot, no worker process, and the branch named on the tracker (issue #175).
  : > "$GH_STUB_RECORD"; : > "$PI_STUB_LOG"
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1); status=$?
  assert_eq "0" "$status" "nothing eligible is an explicit non-error"
  assert_contains "$out" "nothing eligible" "the run says why it stopped"
  assert_eq "0" "$(jq -r '.items | length' "$(state_file "$p")")" "no budget slot was spent on the item"
  assert_eq "needs-decision" "$(jq -r '.excluded[] | select(.issue == 21) | .verdict' "$(state_file "$p")")" \
    "the item is recorded as awaiting a decision rather than dropped"
  assert_contains "$(jq -r '.excluded[] | select(.issue == 21) | .reason' "$(state_file "$p")")" "fix/issue-21-" \
    "the recorded verdict names the branch"
  assert_eq "" "$(cat "$PI_STUB_LOG" 2>/dev/null || true)" "no agent process was started for it"
  log=$(cat "$GH_STUB_RECORD")
  assert_contains "$log" "agent/needs-decision" "the previous attempt's work is escalated, not thrown away"
  assert_contains "$log" "status/on-hold" "and the item is put on hold"
  assert_contains "$log" "fix/issue-21-" "the comment names the branch"
  assert_eq "0" "$(grep -c 'issue close' "$GH_STUB_RECORD" || true)" "nothing is closed"
}
# The pre-screen cannot see a branch that did not exist when it ran, so the start's own check stays the
# authoritative one — and what that check does with the branch is decided by what the branch carries: a blocked
# attempt (commits, no archived change of its own) is renamed aside and the item worked, so an attempt that
# appears while the run is open cannot park the item on a decision nobody stated (#232).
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
# An item whose earlier attempt *finished* — its branch carries one archived change the base does not have
# and a verification record that is green — is an item no later path could take: `start-item` refuses the
# branch and two such refusals end a run (issue #176). The branch is merged onto the base and the item is
# closed through the run's own closure path, with the branch, its commits and the evidence it was checked
# for recorded in the run state and named in the report.
# A branch is a later run's only view of an earlier attempt, so the verdict a reviewer reached has to live on
# it: the run commits the refusal into the change's own evidence directory, on the item's branch (#185).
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
# A round that answered *no* is an answer, and it is written beside the round it answers (#975). The refusal used to
# be written after the loop, where only the last round is known, so a round that refused and was then repaired left
# its announcement and nothing else: measured over the archive 2026-11-19, 156 `review-round-1-requested.md`, 76
# `review-round-1-passed.md`, 62 `review-round-2-requested.md` and 2 `review-failed-round-1.md`, against roughly 80
# rounds that did not pass at their first round — the rate was derivable only by subtracting two other markers, and
# only where both survived.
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
# The round is readable from the branch in both directions, which is what makes an unanswered one a fact rather
# than a silence: the run announces the round before its reviewer starts and records the answer when it arrives
# (issue #262). Without the announcement the only record of a round is its refusal or its pass, so a reviewer
# killed mid-answer left a branch that read exactly like a passed one.
case_run_announcesAndRecordsTheReviewRound() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p evidence commits
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 --review on >/dev/null 2>&1 || fail "the run itself failed"

  evidence=$(git -C "$p" ls-tree -r --name-only main -- openspec/changes/archive/2026-01-01-fix-demo/evidence)
  assert_contains "$evidence" "review-round-1-requested.md" \
    "the round is announced on the branch before the reviewer runs"
  assert_contains "$evidence" "review-round-1-passed.md" "and the answer is recorded when it arrives"
  commits=$(git -C "$p" log --format=%s main)
  assert_contains "$commits" "round 1 requested" "the announcement is a commit on the branch"
  assert_contains "$commits" "round 1 passed" "and so is the answer"
}
# The order the two judgements happen in, which is the whole of issue #758: the diff is read **before** the item's one
# gate, so a finding a reader can make from the diff alone costs one pass instead of a gate and a second full pass —
# measured on the loop's archive, 61 % of 227 items' spend (1 581 of 2 591 Mtok) is charged after the earlier of an
# item's first gate and its first focused suite run (`tools/loop-spend.py`'s predicate before #1008 split the two),
# and 117 child sessions ran the gate three times or more. The case stages the sequence a real item takes: the change
# child stops at the diff, the reviewer refuses what it reads, and the child that runs the gate is handed the findings.
# What it asserts that the older order cannot produce: the reviewer's round is logged before the gate command is
# reached, the findings are in the gate child's prompt, and the item still spends exactly one gate.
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
# The round before the gate reads a diff its own cap halved (issue #969). The cap cuts each part of the round's input
# at `LOOP_REVIEW_INPUT_MAX_BYTES`, and an input cut past half is a diff whose middle the round cannot see. The record
# of 2026-11-18T22:18Z does not make such a cut the cause of a round ending at `LOOP_CHILD_TURNS_MAX_REVIEWER_PRE_GATE`:
# the three pre-gate rounds that ended there with no verdict had no pre-gate input cut past half. The same record has
# the cap cutting 5 of 8 review inputs — 67 % of #901's, 67 % of #902's, 47 % of #894's, 38 % of #931's, 5 % of #963's
# — and `reviewer-pre-gate` spending 60.3 Mtok (25 % of the run's 240.6 Mtok). A larger cap moves the cut rather than
# removing it, so the share the cut already measured is read as the round's precondition: past half, no child is
# launched and the item records why, while the gate child and the item's first round run exactly as they did.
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
# The other half of the same rule (issue #969): a cut under half is a diff a round reads whole enough to judge, so it
# still runs — #963's 5 % cut is the population the rule must keep, and skipping it would drop a round that was going
# to answer. The case stages a real cut (the cap removes bytes, and the scale records the share) and asserts the share
# it staged is under half, so a fixture that drifted past the figure cannot pass as this case.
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
# The round before the gate is advisory by its own words (`prompts/pre-gate-review.md`): what it may do is hand
# findings to the child that runs the gate, and it is not a round of the review budget. An answer that never arrived
# is therefore not a refusal (issue #953): measured on the run of 2026-11-17T10:58Z, two items (#916 and #917) saw
# their reviewer answer the run with a question (`Want me to execute review against diff?`), the byte-identical retry
# asked the same question, and the second cut refused an item whose gate had never been started — 20.4 Mtok and 3
# commits handed to a person. The round is recorded `unanswered` and the gate child runs: the gate supplies the item's
# only verdict, which is what it was going to do anyway.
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
# The reading a restart replaced is not the round's first attempt: a round whose answer was cut on its way to the
# file is asked again (`<round>-retry.md`), and it is that retry the restart stands in place of. A predicate that
# reads the replaced reading off the restart's own name reaches back past the retry to the empty attempt before it,
# so the file quotes a reading that wrote nothing and the findings the run paid a session for are in no record the
# item keeps (issue #1045).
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
# A restart is asked again in its own turn: its answer is cut on its way to the file, so the run asks once more
# (`<round>-restart-retry.md`) and that retry is ended at a bound. The reading the retry replaced is the restart's,
# not the round's first answer — a name-derived reading reaches back past the restart to a reading the retry was
# never handed (issue #1045).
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
# A run's success path commits the item's work on the item's own branch and then closes the item; the only
# merge in the loop was the adoption of a *previous* attempt, which needs the item to be visited again, so a
# closed item's fix stayed on `fix/issue-N-…` while the tracker read `status/fixed-by` — measured 2026-10-20 on
# #201, whose two commits a person fast-forwarded onto `main` by hand 35 minutes later (issue #229). The run
# merges the branch it committed before it closes the item.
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
  assert_eq "$(git -C "$p" rev-parse "$last")" "$(git -C "$p" rev-parse main)" \
    "the base is the merge of the branch, not a second commit of its own"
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
# The base a run hands each item is the run's own variable, and a merge advances it (issue #252).
# `merge_committed_branch` declared `base` in its own `local` list, so `loop_state set-base` moved the state file
# while the run kept the commit it read once at its start: every later item was handed the run-start commit as
# `BASE=`, and its review diff carried every change the run had already merged. Measured 2026-10-22: by item #116
# the round-1 diff was 441 KB and named ten archived changes of items that had closed hours before, and a
# falsification was recorded `skipped` because the tree was compared with a base several merges old. Two items
# closed by merge in one run — the second one's prompt and diff carry nothing of the first.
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
# A kept worktree carries the test results a build wrote, and a child the round cap ended leaves the half-written
# state of its own gate behind (issue #253: item #116's killed Gradle left
# `auto/build/test-results/testDebugUnitTest/binary/in-progress-results-generic.bin`, and the next gate failed with
# `java.io.EOFException` on infrastructure instead of on a case). Before the run read the gate's own tally directory
# it read the gate's evidence out of the tree after a worker, so a directory an earlier item wrote was counted as the
# next item's gate — and the refusal it owes could not fire against it. The first item here leaves a green tally in
# the gate's directory; the second writes a change and claims a gate, but no tally of its own.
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
  assert_eq "blocked" "$(jq -r '.items[1].verdict' "$(state_file "$p")")" \
    "the second item is not closed on a test result its own gate never wrote"
  assert_contains "$(jq -r '.items[1].note' "$(state_file "$p")")" "the gate's tally directory holds no XML" \
    "the block names the gate result it could not find"
  assert_contains "$(cat "$run_log")" "app/build/test-results" \
    "and the run names the stale results it removed before that child"
}
