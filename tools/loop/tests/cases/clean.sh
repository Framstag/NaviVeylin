#!/usr/bin/env bash
# The `clean#` cases — bodies only (issue #1130). the cleanup pass.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

# A branch the loop made is a leftover like any other: the one command that answers "what has the loop left
# behind" removes the branches whose patches are in the base, and keeps the ones that carry work and the ones
# a worktree holds.
case_clean_sweepsOnlyWhatIsInTheBase() {
  # files: tools/loop/loop-clean.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  # A branch whose patch is in the base: it was merged, so it carries nothing.
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge"
  # A branch that carries work the base does not have.
  git -C "$p" switch -c fix/issue-2-work >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the work\n' > "$p/work.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the work (#2)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  # A branch a worktree holds: a tree in use.
  git -C "$p" worktree add -b fix/issue-3-held "$p/.pi/worktrees/held" main >/dev/null 2>&1 || fail "could not add the worktree"

  out=$(run_clean "$p" 2>&1) || fail "the report failed"
  assert_contains "$out" "would remove fix/issue-1-landed" "the landed branch is named as removable"
  assert_contains "$out" "kept fix/issue-2-work" "the branch that carries work is kept"
  assert_contains "$out" "kept fix/issue-3-held" "the branch a worktree holds is kept"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null ||
    fail "the report removed a branch"

  out=$(run_clean "$p" --apply 2>&1) || fail "the sweep failed"
  assert_contains "$out" "removed fix/issue-1-landed" "the landed branch is removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-1-landed >/dev/null 2>&1 &&
    fail "the landed branch survived the sweep"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-2-work >/dev/null ||
    fail "the branch that carries work was removed"
  git -C "$p" rev-parse --verify --quiet refs/heads/fix/issue-3-held >/dev/null ||
    fail "the branch a worktree holds was removed"
}
# The run keeps one worktree, and a tree under `.pi/worktrees/` that no configuration, no state field and no branch
# marker names is named by nothing at all — the report had no arm for it, which is how the per-item trees of the
# runs that kept one tree per item accumulated unmeasured (issue #803; measured 2026-11-06, `.pi/worktrees/` held
# ten directories and one of them was the run's). A tree is a leftover by what it *holds*, the same reading a
# branch gets one level down: uncommitted changes are somebody's work and keep the tree, a base or a HEAD that
# cannot be read keeps it for the same reason, and everything else is `--apply`'s — which the report names and never
# removes without it.
case_clean_reportsAWorktreeNoRunKeeps() {
  # files: tools/loop/loop-clean.sh tools/loop/worktree.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p kept leftover dirty unknown out
  p=$(new_project)
  init_state "$p" 1 90
  run_worktree "$p" create --branch loop-test >/dev/null || fail "worktree create failed"
  kept="$p/.pi/worktrees/loop"
  leftover="$p/.pi/worktrees/767"
  dirty="$p/.pi/worktrees/779"
  git -C "$p" worktree add -b item-767 "$leftover" main >/dev/null 2>&1 || fail "could not add the unnamed worktree"
  git -C "$p" worktree add -b item-779 "$dirty" main >/dev/null 2>&1 || fail "could not add the second unnamed worktree"
  printf 'work nobody committed\n' > "$dirty/attempt.txt"

  out=$(run_clean "$p" 2>&1) || fail "the report failed: $out"
  assert_contains "$out" "${leftover#"$p"/}" "the report names the tree no run keeps"
  assert_matches "$out" "would remove ${leftover#"$p"/} \\([0-9]+ B\\) — no run keeps it" \
    "the tree no run keeps is named with its size"
  assert_contains "$out" "${dirty#"$p"/}" "and the tree somebody is working in"
  [ -d "$leftover" ] || fail "the report removed a worktree without --apply"
  [ -d "$dirty" ] || fail "the report removed the tree somebody is working in"

  out=$(run_clean "$p" --apply 2>&1) || fail "the cleanup failed: $out"
  [ ! -e "$leftover" ] || fail "--apply kept the tree no run keeps"
  [ -d "$dirty" ] || fail "--apply removed a tree with uncommitted work"
  assert_contains "$out" "uncommitted" "the tree it keeps is named with the reason it is kept"
  [ -d "$kept" ] || fail "--apply removed the run's own worktree"

  # An unreadable base is the same unknown the branch arm one screen above keeps every branch on: a tree is not
  # "carries nothing" because the question could not be asked, so `--apply` keeps it and names the reason.
  unknown="$p/.pi/worktrees/781"
  git -C "$p" worktree add -b item-781 "$unknown" main >/dev/null 2>&1 || fail "could not add the third unnamed worktree"
  out=$(LOOP_BASE_REF=no-such-base run_clean "$p" --apply 2>&1) ||
    fail "the cleanup failed on an unreadable base: $out"
  assert_contains "$out" "kept ${unknown#"$p"/} — the base no-such-base or the tree's HEAD cannot be read" \
    "a tree whose base cannot be read is kept, and the reason is named"
  [ -d "$unknown" ] || fail "--apply removed a tree it could not judge"
  [ -d "$kept" ] || fail "--apply removed the run's own worktree on an unreadable base"
}
# A suite ended by a signal removes its scratch tree the way a failing one does (issue #210): INT, TERM and
# HUP are trapped beside EXIT. The suite is this project's own driver, driven with a cases file of its own
# whose one case sleeps — a suite in the middle of a case is exactly that — and it is ended with TERM in that
# window. The scratch root is the loop's recorded one (`LOOP_TMP_DIR`, a temporary directory of this case's
# own), which is also the root `loop-clean` reports; `SIGKILL` is not tested because nothing can trap it, and
# those trees are what `loop-clean` is for.
case_clean_interruptedSuiteRemovesItsScratchTree() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested suite pid status tree i tmp conf
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  # the driver is this project's; the engine and the issue tooling are the ones under test, so the nested
  # suite reads the same `lib.sh` (`LOOP_TMP_DIR`, `LOOP_SELFTEST_PREFIX`) the real one does
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#sleeps')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 30; }
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#sleeps' >/dev/null 2>&1 &
  pid=$!
  tree=""
  for i in $(seq 1 100); do
    tree=$(ls -d "$tmp/${LOOP_SELFTEST_PREFIX:-loop-selftest.}"* 2>/dev/null | head -1)
    [ -n "$tree" ] && [ -d "$tree" ] && break
    sleep 0.1
  done
  [ -n "$tree" ] || { kill -9 "$pid" 2>/dev/null; fail "the suite never created a scratch tree under the recorded root $tmp"; }
  sleep 0.3   # the suite is inside its case now
  kill -TERM "$pid"
  wait "$pid"; status=$?
  [ "$status" -ne 0 ] || fail "a suite ended by TERM reported success (exit 0) — a false PASS"
  [ ! -e "$tree" ] || fail "the scratch tree survived TERM: $tree ($(du -sh "$tree" | cut -f1))"
}
# `loop-clean` is the one command that answers "what did the loop leave, and how much is it": it reports
# without removing, removes with `--apply`, removes only the recorded build paths and only scratch trees old
# enough that no suite can be writing into them, and finds nothing on a second run (issue #210).
case_clean_reportsWithoutApplyAndRemovesWithIt() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p w tmp conf out n1 n2
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  # a build the next run would pay for, and one stale scratch tree beside one a suite is writing into
  mkdir -p "$w/app/build/test-results/test" "$w/app/build/blobs"
  head -c 65536 /dev/zero > "$w/app/build/blobs/blobs.bin"
  tmp="$d/tmp"
  mkdir -p "$tmp/loop-selftest.stale/sub" "$tmp/loop-selftest.fresh"
  printf 'the killed suite left this\n' > "$tmp/loop-selftest.stale/sub/file"
  touch -d '3 hours ago' "$tmp/loop-selftest.stale/sub/file" "$tmp/loop-selftest.stale/sub" "$tmp/loop-selftest.stale"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would remove" "without --apply it reports what it would remove"
  assert_contains "$out" "app/build" "naming the kept worktree's build output"
  assert_contains "$out" "loop-selftest.stale" "and the tree a killed suite left"
  assert_contains "$out" "loop-selftest.fresh" "and the tree it leaves alone"
  [ -d "$w/app/build" ] || fail "the report removed the build output without --apply"
  [ -d "$tmp/loop-selftest.stale" ] || fail "the report removed a scratch tree without --apply"
  n1=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: would remove [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$n1" ] || fail "the report names no total: $out"
  [ "$n1" -ge 65536 ] || fail "the report undercounts what it would reclaim: $n1 B for 65536 B of build output"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed 2 path(s)" "--apply removes both what it named"
  [ ! -e "$w/app/build" ] || fail "the build output survived --apply"
  [ ! -e "$tmp/loop-selftest.stale" ] || fail "the stale scratch tree survived --apply"
  [ -d "$tmp/loop-selftest.fresh" ] || fail "--apply removed a scratch tree younger than the stale threshold"
  [ -f "$w/demo-fix.txt" ] || fail "the cleanup removed a source file from the worktree"
  assert_eq "" "$(git -C "$w" status --porcelain)" "and left the worktree's git state untouched"
  n2=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: removed [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  assert_eq "$n1" "$n2" "what it reported and what it removed are the same bytes"

  out=$(run_clean "$p" --apply) || fail "the second --apply failed: $out"
  assert_contains "$out" "nothing to remove" "a second run is a no-op"
}
# The item directories are the loop's largest leftover: one per item, holding the stream every child of it appended to,
# and no arm of this report named them (issue #802; measured 2026-11-06, `.pi/issue-loop/` held 3.6 GB over 264 of
# them). They are also the loop's evidence, so a directory is released only when nothing inside it has been written
# for `LOOP_ITEM_ARCHIVE_DAYS` **and** the run recorded the item landed and its issue closed — an item whose issue is
# still open, or whose landing the run was not allowed to close, is kept and named. `--apply` is still the only path
# that removes one, and a `0` retention releases nothing.
case_clean_reportsAnAgedItemDirectory() {
  # files: tools/loop/loop-clean.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf items conf out n1 n2
  p=$(new_project)
  init_state "$p" 1 90
  sf=$(state_file "$p")
  items="$p/.pi/issue-loop/items"
  mkdir -p "$items/41" "$items/42" "$items/43" "$items/44"
  head -c 4096 /dev/zero > "$items/41/events.jsonl"
  head -c 2048 /dev/zero > "$items/42/events.jsonl"
  head -c 1024 /dev/zero > "$items/43/events.jsonl"
  head -c 512 /dev/zero > "$items/44/events.jsonl"
  touch -d '40 days ago' "$items/41/events.jsonl" "$items/41" \
                            "$items/42/events.jsonl" "$items/42" \
                            "$items/43/events.jsonl" "$items/43"
  # The state is the reading the arm asks: 41 landed and closed, 42 landed but the issue could not be closed, 43 never
  # landed, 44 landed and closed but written a minute ago.
  jq '.items = [
    {"issue": 41, "result": "done", "metrics": {"closed": "yes"}},
    {"issue": 42, "result": "done", "metrics": {"closed": "no"}},
    {"issue": 43, "result": "blocked", "metrics": {"closed": "no"}},
    {"issue": 44, "result": "done", "metrics": {"closed": "yes"}}]' "$sf" > "$sf.new" &&
    mv "$sf.new" "$sf" || fail "could not record the four items in the run's state"

  # A retention of `0` is the switch: the arm reports and removes nothing.
  conf="$p/loop-off.conf"
  # The line is written whether or not the configuration already carries it, so the case fails on the arm's behaviour
  # and never on a key its own tree has not recorded yet.
  { sed 's/^LOOP_ITEM_ARCHIVE_DAYS=.*/LOOP_ITEM_ARCHIVE_DAYS=0/' "$LOOP_CONF"; printf 'LOOP_ITEM_ARCHIVE_DAYS=0\n'; } > "$conf" ||
    fail "could not record the retention off"
  grep -qx 'LOOP_ITEM_ARCHIVE_DAYS=0' "$conf" || fail "this case could not switch the retention off in loop.conf"
  out=$(LOOP_CONF="$conf" run_clean "$p" --apply) || fail "loop-clean failed with the retention off: $out"
  assert_contains "$out" "kept every item" "a 0 retention releases nothing"
  [ -d "$items/41" ] || fail "a 0 retention removed an item directory"

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would remove items/41" "the landed, closed and aged item is reported"
  assert_contains "$out" "kept items/42 — the issue it belongs to is not closed" \
    "an item whose issue is still open is kept and named"
  assert_contains "$out" "kept items/43" "and one that never landed is kept too"
  assert_contains "$out" "kept items/44 — written within 14 days" "a freshly written item is kept by its age"
  assert_not_contains "$out" "would remove items/42" "a kept item is never named as removable"
  [ -d "$items/41" ] || fail "the report removed an item directory without --apply"
  n1=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: would remove [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ -n "$n1" ] || fail "the report names no total: $out"
  [ "$n1" -ge 4096 ] || fail "the report undercounts the item directory it would remove: $n1 B"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed items/41" "--apply removes the item it reported"
  [ ! -e "$items/41" ] || fail "the aged, landed item directory survived --apply"
  [ -d "$items/42" ] || fail "--apply removed an item whose issue is still open"
  [ -d "$items/43" ] || fail "--apply removed an item that never landed"
  [ -d "$items/44" ] || fail "--apply removed an item younger than the retention"
  n2=$(printf '%s\n' "$out" | sed -n 's/^loop-clean: removed [0-9][0-9]* path(s), \([0-9][0-9]*\) B.*/\1/p' | head -1)
  [ "$n1" -le "$n2" ] || fail "--apply removed less than the report named: $n1 B reported, $n2 B removed"
  return 0
}
# The source a landed item consumed is reported by the clean command, with its size, and removed only by `--apply`.
case_clean_aConsumedChangeIsReported() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  [ -d "$src" ] || fail "the case needs the source to survive the landed item"
  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would remove openspec/changes/add-prepared-change" "the source is reported"
  assert_matches "$out" "would remove openspec/changes/add-prepared-change \\([0-9][0-9]* B\\) — the change #31 consumed" \
    "with its size and the item that consumed it"
  [ -d "$src" ] || fail "the report removed the source without --apply"
}
case_clean_aSecondRunFindsNothing() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed openspec/changes/add-prepared-change" "--apply removes the consumed source"
  [ -e "$src" ] && fail "the consumed source survived --apply"
  out=$(run_clean "$p" --apply) || fail "the second --apply failed: $out"
  assert_contains "$out" "nothing to remove" "a second run finds nothing of it"
}
# The record that names a consumed source outlives the run that consumed it, and the run's own state does not: the
# next run's `init` replaces `.changeCopies` and `.items` with its own, and the item's durable record is
# `items/<issue>/change-copy.json`, which this arm never read (issue #1114). Measured 2026-11-27 in this project's
# tree: `openspec list` reports eight sources as in-progress whose archived twin is complete and whose own tasks are
# all unchecked — `the-displayed-viewport-is-one-projection`, `the-loop-core-exists-and-compiles` and six more.
case_clean_aConsumedSourceIsReadDurably() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out n
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  [ -d "$src" ] || fail "the case needs the source to survive the landed item"
  run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 || fail "the next run's init failed"
  assert_eq "" "$(run_state "$p" get '.changeCopies // ""')" "the next run's state no longer names the copy"
  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_matches "$out" "would remove openspec/changes/add-prepared-change \\([0-9][0-9]* B\\) — the change #31 consumed" \
    "the durable record still names the consumed source"
  n=$(printf '%s\n' "$out" | grep -c 'add-prepared-change')
  assert_eq "1" "$n" "and it is named once, not once per record that holds it"
}
# The other reading the same record owes: a prepared change whose own tasks are partly checked is being worked in
# slices, and its archived twin is the earlier slice's, not this one's. Measured 2026-11-27:
# `openspec/changes/settings-taxonomy-and-surface` carries 11 checked and 24 open tasks and two archived twins, and an
# item landed from it — a rule that read the twin alone would delete the change the next slice is prepared from.
case_clean_aChangeWorkedInSlicesIsKept() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/loop-clean.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/check-change-readiness.sh tools/pi-child-events.sh tools/tooling.json
  local d p src out
  d=$(scratch); p=$(new_project)
  tier_b_change "$p" add-prepared-change
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario tier-b)
  stub_success "$d"
  run_loop "$p" --items 1 --minutes 90 >/dev/null 2>&1 || true
  src="$p/openspec/changes/add-prepared-change"
  [ -d "$src" ] || fail "the case needs the source to survive the landed item"
  printf -- '- [x] the first slice, which landed\n- [ ] the second slice, which is still owed\n' > "$src/tasks.md"
  run_state "$p" init --items 1 --minutes 90 >/dev/null 2>&1 || fail "the next run's init failed"
  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "kept openspec/changes/add-prepared-change" "the change the next slice is prepared from is kept"
  assert_contains "$out" "a task of its own is checked" "and the report says which reading kept it"
}
# A suite ended by a signal ends the case *and every process that case started* (issue #213). The scratch-tree
# case above proves the tree goes; the processes still polling inside it did not. Measured 2026-10-20: five
# `tools/loop/run.sh --items 1 --minutes 90 --review off` processes, each with its `sleep 1` child, still running
# 55 to 100 min after their suites had ended, every one of them at a working directory that had already been
# deleted. The driver starts a case in a process group of its own (`set -m`) and signals that group, so a case
# that leaves a child of its own behind is the proof: both pids it wrote down must be gone when the suite is.
case_clean_interruptedSuiteEndsItsProcessGroup() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf pid status i p survivors driver_alive
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  # The case writes down the two pids it must not leave behind — its own process and the child it started — and
  # then waits: a suite in the middle of a case is exactly that.
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'PROBE'
LOOP_SHELL_CASES=('stub#sleepsWithAChild')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  sleep 300 &
  printf '%s\n' "$BASHPID" "$!" > "$PROBE_PIDS"
  wait
}
PROBE
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf" PROBE_PIDS="$d/probe-pids"

  bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#sleepsWithAChild' >/dev/null 2>&1 &
  pid=$!
  for i in $(seq 1 200); do
    [ -f "$PROBE_PIDS" ] && [ "$(grep -c . "$PROBE_PIDS")" -ge 2 ] && break
    sleep 0.1
  done
  if [ ! -f "$PROBE_PIDS" ] || [ "$(grep -c . "$PROBE_PIDS")" -lt 2 ]; then
    kill -9 "$pid" 2>/dev/null
    fail "the case never wrote the two pids it runs with — the probe cannot see the case at all"
  fi
  kill -TERM "$pid"
  # A bound on the check, not on the case: a suite that has taken TERM is supposed to be gone at once, and the
  # tree it removes at exit is the tree of a case that is still running on the tree before the fix.
  for i in $(seq 1 100); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  driver_alive=0
  kill -0 "$pid" 2>/dev/null && driver_alive=1
  survivors=""
  for p in $(cat "$PROBE_PIDS"); do
    for i in $(seq 1 50); do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done
    kill -0 "$p" 2>/dev/null && survivors="$survivors $p"
  done
  if [ "$driver_alive" -eq 1 ] || [ -n "$survivors" ]; then
    # The case's own leftovers go, so a red run leaves the tree exactly as it found it — a `sleep` or a subshell
    # of this case's own would be the very leftover this case is about.
    kill -9 "$pid" $survivors 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "10 s after TERM the suite was still running its case (driver alive: $driver_alive) and left $(printf '%s' "$survivors" | wc -w) process(es) of it running:$survivors — a suite ended by a signal must end the case and everything the case started, at once"
  fi
  wait "$pid"; status=$?
  [ "$status" -ne 0 ] || fail "a suite ended by TERM reported success (exit 0) — a false PASS"
}
# A tree is not all a killed suite leaves: the processes working in it keep running, and nothing reported or ended
# them (issue #213). `loop-clean` reads a process's working directory, reports the ones standing inside a scratch
# tree it would remove, and ends them with `--apply` — and never signals a process inside a tree it keeps, which
# is a live suite's.
case_clean_reportsAndEndsAProcessLeftInAScratchTree() {
  # files: tools/loop/loop-clean.sh tools/pi-child-events.sh tools/tooling.json
  local d p tmp conf out stale fresh i alive
  d=$(scratch); p=$(new_project); tmp="$d/tmp"
  mkdir -p "$tmp/loop-selftest.stale" "$tmp/loop-selftest.fresh"
  touch -d '3 hours ago' "$tmp/loop-selftest.stale"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # Two processes this case starts, each at a working directory inside one of the trees: the stale one is what a
  # killed suite leaves, the fresh one is what a live suite looks like.
  ( cd "$tmp/loop-selftest.stale" && exec sleep 300 ) &
  stale=$!
  ( cd "$tmp/loop-selftest.fresh" && exec sleep 300 ) &
  fresh=$!
  # The case's own cleanup, so a red run leaves no `sleep` of its own: the very leftover this case is about. The
  # pids are global because the trap fires when this case's subshell exits, after this function has returned.
  CASE_SLEEPS="$stale $fresh"
  trap 'kill -9 $CASE_SLEEPS 2>/dev/null; CASE_SLEEPS=""' EXIT

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "would end process $stale" "the report names the process standing inside the tree it would remove"
  assert_contains "$out" "loop-selftest.stale" "and the tree that process is in"
  assert_not_contains "$out" "would end process $fresh" "a process inside a tree it keeps is a live suite's and is not named"
  kill -0 "$stale" 2>/dev/null || fail "the report ended a process without --apply"
  [ -d "$tmp/loop-selftest.stale" ] || fail "the report removed the tree without --apply"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "ended process $stale" "--apply names the process it ends"
  assert_contains "$out" "and ended 1 process(es)" "and counts it in the summary"
  alive=1
  for i in $(seq 1 50); do kill -0 "$stale" 2>/dev/null || { alive=0; break; }; sleep 0.1; done
  [ "$alive" -eq 0 ] || fail "the process survived --apply — the tree it was working in was removed under it"
  kill -0 "$fresh" 2>/dev/null || fail "--apply ended a process inside a tree it kept"
  [ ! -e "$tmp/loop-selftest.stale" ] || fail "the stale tree survived --apply"
  [ -d "$tmp/loop-selftest.fresh" ] || fail "--apply removed a tree younger than the stale threshold"
}
# The scratch trees a suite leaves are made under the root of the tree the suite runs *in*, and the gate runs
# `tools/loop/tests/loop-selftest.sh` inside the kept worktree — so the trees that accumulate are under the worktree's own
# `.pi/tmp`, which a report run from the project never looked in (issue #274). Measured 2026-10-23: four
# `loop-selftest.*` trees there, 305 MB in total, three of them past the 120-minute threshold, and
# `loop-clean` printed `self-test scratch trees under .pi/tmp` with no entry; four `run.sh` poll loops stood in
# them at 6 h 53 min to 8 min of age, three long past their 90-minute budget. The report scans both roots with
# the same age rule and the same process evidence, so a tree a live suite is writing into is still kept.
case_clean_reportsTheWorktreesScratchTreesToo() {
  # files: tools/loop/loop-clean.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-selftest.sh tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p w tmp conf out stale i alive
  d=$(scratch); p=$(new_project); w="$p/.pi/worktrees/loop"; tmp="$d/tmp"
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  mkdir -p "$w/.pi/tmp/loop-selftest.stale" "$w/.pi/tmp/loop-selftest.fresh" "$tmp"
  touch -d '3 hours ago' "$w/.pi/tmp/loop-selftest.stale"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # The process half reads the same evidence in the same tree: a process standing inside the worktree's stale
  # tree is what a killed suite left, and one in its fresh tree is a live suite's.
  ( cd "$w/.pi/tmp/loop-selftest.stale" && exec sleep 300 ) &
  stale=$!
  CASE_SLEEPS="$stale"
  trap 'kill -9 $CASE_SLEEPS 2>/dev/null; CASE_SLEEPS=""' EXIT

  out=$(run_clean "$p") || fail "loop-clean failed: $out"
  assert_contains "$out" "self-test scratch trees under .pi/worktrees/loop/.pi/tmp" \
    "the report names the kept worktree's own scratch root beside the invocation's"
  assert_contains "$out" "loop-selftest.stale" "and the tree a killed suite left there"
  assert_contains "$out" "would end process $stale" "and the process standing in it"
  assert_contains "$out" "loop-selftest.fresh" "while the tree a live suite may be writing into is kept"
  [ -d "$w/.pi/tmp/loop-selftest.stale" ] || fail "the report removed a scratch tree without --apply"

  out=$(run_clean "$p" --apply) || fail "loop-clean --apply failed: $out"
  assert_contains "$out" "removed" "--apply removes what it named"
  [ ! -e "$w/.pi/tmp/loop-selftest.stale" ] || fail "the worktree's stale scratch tree survived --apply"
  [ -d "$w/.pi/tmp/loop-selftest.fresh" ] || fail "--apply removed a tree younger than the stale threshold"
  alive=1
  for i in $(seq 1 50); do kill -0 "$stale" 2>/dev/null || { alive=0; break; }; sleep 0.1; done
  [ "$alive" -eq 0 ] || fail "the process inside the worktree's tree survived --apply"
  [ -f "$w/demo-fix.txt" ] || fail "the cleanup removed a source file from the worktree"
}
# `--worktree .` names the tree the report is run from, and then the invocation's scratch root and the one that tree
# resolves are one directory written two ways (`$LOOP_ROOT/.` against `$LOOP_ROOT`). Compared as strings the two never
# match, so the same trees would be listed twice and their bytes counted twice while `--apply` removes them once — a
# report whose total is a lie (issue #274, round-1 review). `--apply` hides it (the second pass finds the tree already
# gone), so the report is what this case reads: one heading, one entry, one count.
case_clean_worktreeDotSweepsTheOneRootOnce() {
  # files: tools/loop/loop-clean.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-selftest.sh tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/ tools/tooling.json tools/pi-child-events.sh
  local d p out headings entries
  d=$(scratch); p=$(new_project)
  mkdir -p "$p/.pi/tmp/loop-selftest.stale"
  printf 'a killed suite left this\n' > "$p/.pi/tmp/loop-selftest.stale/file"
  touch -d '3 hours ago' "$p/.pi/tmp/loop-selftest.stale/file" "$p/.pi/tmp/loop-selftest.stale"

  out=$(run_clean "$p" --worktree .) || fail "loop-clean --worktree . failed: $out"
  headings=$(printf '%s\n' "$out" | grep -c 'self-test scratch trees under' || true)
  assert_eq 1 "$headings" "--worktree . names this tree, so its one scratch root gets one heading"
  entries=$(printf '%s\n' "$out" | grep -c 'would remove loop-selftest.stale' || true)
  assert_eq 1 "$entries" "and the tree a killed suite left is listed once, not once per way of spelling the root"
  assert_contains "$out" "would remove 1 path(s)" "and counted once"
}
# A process still standing in a scratch tree is a leftover whatever its tree's state, and the kernel shows a
# deleted tree with ` (deleted)` appended to the cwd it reports. That suffix is why the leftovers of a killed
# suite matched neither `loop-clean.sh`'s tree test nor its process test (issues #213, #233): the run was there,
# at a path that no longer existed, and was invisible to both.
case_clean_endsARunWhoseTreeIsAlreadyDeleted() {
  # files: *
  local d tree pid seen survived
  d=$(scratch); tree="$d/suite.tree/case.1"
  mkdir -p "$tree" || fail "could not create the scratch tree"
  ( cd "$tree" && exec sleep 300 ) &
  pid=$!
  seen=""
  for _ in $(seq 1 100); do
    seen=$( loop_pids_under "$d/suite.tree" )
    [ -n "$seen" ] && break
    sleep 0.1
  done
  [ -n "$seen" ] || { loop_end_pid "$pid"; fail "a process standing in the scratch tree was not reported before the tree was removed"; }

  # …and with the tree gone, the same test still finds it: the cwd `/proc` reports carries the kernel's marker.
  rm -rf "$d/suite.tree"
  seen=$( loop_pids_under "$d/suite.tree" )
  [ -n "$seen" ] || { loop_end_pid "$pid"; fail "a process whose tree is already deleted was not reported — the leftovers of a killed suite are exactly those"; }

  loop_end_pids_under "$d/suite.tree" --quiet
  survived=1
  for _ in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || { survived=0; break; }
    sleep 0.1
  done
  [ "$survived" -eq 0 ] || { loop_end_pid "$pid"; fail "the sweep reported the process but did not end it (pid $pid)"; }
}
# A suite that ends *normally* left the `run.sh` its case had started behind (issue #233): `run_case` clears
# `case_pgid` once the last case has been waited for, so the normal exit had no group left to signal, and a process
# the case had put in a group of its own — the shape `run_child` needs for the wall-clock cap — outlived its suite
# by hours at a tree that was then removed (44 of them, 2 to 4.6 h old, a `sleep 1` child each). `on_exit` now sweeps
# the suite's own scratch root on every exit path; this case is the normal one, with no signal at all: the nested
# case starts a process in a group of its own at a working directory inside the suite's scratch root and returns
# while it polls, and the suite must end it before it removes the tree.
case_clean_aTreeWhoseNameIsAPatternIsStillRead() {
  # files: tools/loop/lib.sh
  local d pid reader raw i
  d=$(scratch)/'a[1]*x'
  mkdir -p "$d" || fail "the case could not stage a tree whose name carries pattern metacharacters"
  # A process standing in that tree: the reader matches a link's target against a `find` pattern, so a name holding
  # `[`, `]` and `*` is the one input that tells a literal match from a pattern (`tools/loop/lib.sh`, issue #950).
  ( cd "$d" && exec sleep 30 ) &
  pid=$!
  i=0
  while [ "$i" -lt 20 ]; do
    sleep 0.1
    [ -d "/proc/$pid" ] && break
    i=$((i + 1))
  done
  reader=$(loop_pids_under "$d" | tr '\n' ' ')
  case " $reader " in
    *" $pid "*) ;;
    *) fail "the reader did not name the process standing in a tree named a[1]*x — it answered '${reader:-(none)}'" ;;
  esac
  # …and the tree's own name, asked as `find` reads it unescaped, matches nothing — which is the answer
  # `loop_glob_escaped` exists to keep the reader from giving.
  raw=$(find /proc -maxdepth 2 -name cwd -lname "$d" -print 2>/dev/null | tr '\n' ' ')
  case " $raw " in
    *" $pid "*) fail "the raw pattern matched the tree, so this case does not stage the escaping it pins" ;;
  esac
  kill "$pid" 2>/dev/null
  wait "$pid" 2>/dev/null
  return 0
}
case_clean_suiteThatEndsNormallyEndsTheProcessItsCaseLeft() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf pid status out alive i
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  # The probe case leaves the process behind on purpose: `set -m` gives it a process group of its own — the shape
  # `run_child` uses, which the group signal `on_exit` sends for the case cannot reach once the case is gone — and
  # its working directory is the suite's own scratch tree (`LOOP_TMP`), which is what the sweep reads.
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'PROBE'
LOOP_SHELL_CASES=('stub#leavesAProcessBehind')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  cd "$LOOP_TMP" || exit 1
  set -m
  sleep 300 &
  printf '%s\n' "$!" > "$PROBE_PID"
  exit 0
}
PROBE
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf" PROBE_PID="$d/probe-pid"

  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#leavesAProcessBehind' 2>&1); status=$?
  assert_eq "0" "$status" "a suite whose case leaves a process behind still ends normally: $out"
  [ -f "$PROBE_PID" ] || fail "the probe case never recorded the process it left behind: $out"
  pid=$(head -1 "$PROBE_PID")
  case "$pid" in ''|*[!0-9]*) fail "the probe case recorded no pid: $(cat "$PROBE_PID")" ;; esac
  alive=1
  for i in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || { alive=0; break; }
    sleep 0.1
  done
  [ "$alive" -eq 0 ] || { kill -9 "$pid" 2>/dev/null; fail "the suite ended normally and left the process its case started (pid $pid) polling at a tree it then removed — the leftover of issue #233"; }
}
