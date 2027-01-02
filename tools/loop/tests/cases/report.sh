#!/usr/bin/env bash
# The loop's `report#` cases: what a run reports about what it spent and how — the one group beyond `run#` that the
# 25 344-line cases file carried as its own, moved out byte for byte (issue #1129). A case here is a case of the same
# suite: it is listed by its id (`report#<Name>`), selected by `--case` and `--group report` exactly as before the
# move, and it declares the files it can be affected by in the first line of its body.
#
# Sourced by `tools/loop/tests/loop-selftest.sh` after `loop-cases.sh`, whose top documents the environment every case
# file is handed, and read for its own `loop_shell_cases` immediately after it is sourced (issue #1122).
#
# The rows below are read from the suite's one declaration in `tools/loop/tests/loop-case-index.sh` (issue #1108), by
# group, rather than spelled a second time here: a row added there is a row of this file the moment its body is.

. "${BASH_SOURCE[0]%/*}/../loop-case-index.sh"

loop_shell_cases() {
  loop_shell_cases_moved report
}

# The report's `spent` figure is the run's **work**, and a wait is not work: it moves the deadline with it, so
# counting it would print `budget left 3 items / -30 min` for a run that waited an hour of its two and worked
# nothing — a number nobody can act on. The wait is named beside the figure, because the items' own wall times
# cannot span a hold (they start and end inside a child). The state's window is rewound by hand, because a case
# may not spend two hours waiting to read a number (`BuildTests.md` §6e).
case_report_theSpendIsWorkNotWaiting() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf started deadline out summary
  p=$(new_project); sf=$(state_file "$p")
  init_state "$p" 3 90
  run_state "$p" hold --seconds 3600 --reason "a window outside the run clears in an hour" >/dev/null ||
    fail "the hold was refused"
  started=$(( $(date +%s) - 7200 ))
  deadline=$(( $(date +%s) + 1800 ))
  jq --argjson started "$started" --argjson deadline "$deadline" \
     --arg startedAt "$(date -u -d "@$started" +%Y-%m-%dT%H:%M:%SZ)" \
     --arg deadlineAt "$(date -u -d "@$deadline" +%Y-%m-%dT%H:%M:%SZ)" \
     '.run.startedEpoch = $started | .run.deadlineEpoch = $deadline
      | .run.startedAt = $startedAt | .run.deadlineAt = $deadlineAt' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not rewind the run's window"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  summary=$(printf '%s\n' "$out" | grep 'min · spent ' || true)
  [ -n "$summary" ] || fail "the summary carries no spend figure: $out"
  assert_contains "$summary" "spent 60 min" "two hours of clock with one waited is an hour of work"
  assert_contains "$summary" "paused 60 min in 1 wait(s)" "and the wait is named beside the figure"
  assert_contains "$summary" "budget left 3 items / 30 min" \
    "so the budget the summary derives is the work left and never a negative"
}

# An item the run's own bound ended is named once, and never as the run's clock (issue #850). The action list took
# `resume` from `.result == "cut"` and `recover` from the presence of a leftover, and a cut child leaves a leftover
# whenever it left work — so #847 and #839 of the run of 2026-11-11T11:37:08Z were actions 10 and 11 (`resume`) and
# again 12 and 13 (`recover`), 2 of the 12 lines it printed, while the run's own window closed at 15:14:07Z against a
# 23:05:00Z deadline and neither child was ended by a clock. The record cannot tell the two causes apart: a `cut`
# carries `bound` and no other mechanism, the run's own deadline included (`state.sh done --stop-reason`, and
# `run#childIsEndedAtTheRunsDeadline` reads the deadline's own record as `bound`), so the cause a line names is the
# one the result states — a phase the run ended and the next run resumes — and the item's own note says which bound
# it was. The recovery line is left to the record that carries kept work and no bound cut, which is the shape a tree
# wrote before `cut` existed, and whose end was the run's clock.
case_report_aCutItemIsNamedOnceAndItsKeptWorkWithIt() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p out resume_line cut_patch old_patch
  d=$(scratch); p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' \
    | run_state "$p" queue >/dev/null
  # The item a bound ended, carrying the work its child left: the shape #847's record has.
  cut_patch="$d/leftover-from-killed-run.patch"
  printf 'half-applied\n' > "$cut_patch"
  run_state "$p" done 21 --result cut --verdict cut --stop-reason bound --leftover "$cut_patch" \
    --note "the child reached the recorded context bound of 200000 tokens at 200174 tokens · the run ended this attempt at a bound it enforces, so the item is left for the next run rather than asked about" \
    >/dev/null || fail "the state refused the record of a cut item that kept a patch"
  # …and the record a tree wrote before `cut` existed for the same end, which is the one whose cause the run's own
  # clock is: `blocked`, with the mechanism outside the item's vocabulary and the work still kept beside it.
  old_patch="$d/leftover-from-an-older-tree.patch"
  printf 'unfinished edit\n' > "$old_patch"
  run_state "$p" done 22 --result blocked --verdict blocked --leftover "$old_patch" \
    --note "the run's deadline passed at an earlier moment — the child running then was ended" \
    >/dev/null || fail "the state refused the record of a block that kept a patch"
  out=$(run_report "$p") || fail "the report failed"
  assert_eq "1" "$(printf '%s\n' "$out" | grep -c 'resume #21' || true)" \
    "a cut item is the caller's to resume, on one line: $out"
  assert_not_contains "$out" "recover #21" \
    "and the same item is not named again as one the run's clock ended, which its record denies"
  resume_line=$(printf '%s\n' "$out" | grep 'resume #21' || true)
  assert_contains "$resume_line" "$cut_patch" \
    "the line that names the item carries the work its child left, so the one entry is the whole of what a caller owes it"
  assert_contains "$resume_line" "200174 tokens" \
    "and the item's own note, which is where the bound that ended it is named"
  assert_eq "1" "$(printf '%s\n' "$out" | grep -c 'recover #22' || true)" \
    "the record that carries kept work and no bound cut is the recovery line's own: $out"
  assert_not_contains "$out" "resume #22" \
    "and it is not named as a cut item, because nothing recorded a bound that ended it"
  assert_contains "$(printf '%s\n' "$out" | grep 'recover #22' || true)" "$old_patch" \
    "the recovery line still names the patch the work is kept in"
  return 0
}

# The item path an action names is the loop root's, from either shape of the state (issue #855). The two arms that
# print one — the gate line's transcript and the resume line's item directory — built it as `$state_dir/items/$issue`
# (`report.sh:631`, `:687`, `:701` as HEAD has them), and `state_dir` is the loop directory only while the state is
# the one in place: `state.sh init` keeps the state it replaces under `runs/` (`state.sh:183-199`, `RUNS_DIR` defaulting
# to `<state dir>/runs`, `state.sh:109`), so the report of any *finished* run printed its item paths as
# `<loop>/runs/items/<n>` — a directory the tree does not hold, measured on the run of 2026-11-11T11:37:08Z, whose
# `resume #847` and `resume #839` lines named `.pi/issue-loop/runs/items/847` and `…/839` while
# `.pi/issue-loop/items/847/` held the item's 34 files. The same two lines printed `its work is kept at <patch>`
# twice, because the note `run.sh:3433` wrote already carries the sentence the line appends. So the case prints both
# shapes of the state and reads what each line names: the path is the one the tree holds, in both reports, and the
# sentence the note carries is printed once.
case_report_anActionNamesAnItemPathThatExists() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p patch archived started out block
  d=$(scratch); p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' \
    | run_state "$p" queue >/dev/null
  # The item directories the two arms name, where the tree keeps them: beside the state in place, and never under the
  # `runs/` directory the archive lives in.
  mkdir -p "$p/.pi/issue-loop/items/21" "$p/.pi/issue-loop/items/22"
  printf 'the item transcript\n' > "$p/.pi/issue-loop/items/21/worker-report.md"
  printf 'the item transcript\n' > "$p/.pi/issue-loop/items/22/worker-report.md"
  # #21 is the shape #847 and #839 carry: cut at a bound, with the work its child left kept as a patch, and a note the
  # run already appended the patch's sentence to (`run.sh:3433`).
  patch="$d/leftover-from-killed-run.patch"
  printf 'half-applied\n' > "$patch"
  run_state "$p" done 21 --result cut --verdict cut --stop-reason bound --leftover "$patch" \
    --note "the child reached the recorded context bound of 200000 tokens at 200174 tokens · its work is kept at $patch" \
    >/dev/null || fail "the state refused the record of a bound-cut item that kept a patch"
  # #22 is the item whose gate never completed, which is the arm that names a file inside the item directory. It
  # carries a change, because the arm reads one (issue #881: an item that recorded no change is asked for no gate).
  run_state "$p" done 22 --result blocked --verdict blocked --change fix-demo >/dev/null || fail "the state refused a block with no gate"
  started=$(run_state "$p" get run.startedAt)
  # The report of the state in place, before a later run replaces it.
  out=$(run_report "$p") || fail "the report failed"
  local inplace="$out"
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  archived="$p/.pi/issue-loop/runs/$started.json"

  # A later run replaces the state in place and keeps the one above under `runs/` — the only shape a finished run's
  # report can be printed from.
  init_state "$p" 1 30
  [ -f "$archived" ] || fail "the replaced state was not kept at $archived"

  check_item_paths() { # <the state the report was read from> <its output>
    local shape="$1" out="$2" line path gline gpath
    block=$(actions_block "$out")
    line=$(printf '%s\n' "$block" | grep 'resume #21' || true)
    [ -n "$line" ] || fail "the $shape report names no resume line for #21: $block"
    path=$(printf '%s\n' "$line" | sed -n 's/^.* · transcript \(.*\)$/\1/p')
    [ -d "$path" ] || fail "the $shape report names the item's transcript at $path, which does not exist"
    assert_eq "$p/.pi/issue-loop/items/21" "$path" \
      "the $shape report names the item directory the loop root holds, and not one under runs/"
    assert_eq "1" "$(printf '%s\n' "$line" | grep -o 'its work is kept at' | grep -c .)" \
      "the $shape report prints the sentence the item's own note already carries once, not twice: $line"
    assert_contains "$line" "$patch" "and names the path the work is kept at"
    gline=$(printf '%s\n' "$block" | grep 're-run the gate for #22' || true)
    [ -n "$gline" ] || fail "the $shape report names no gate line for #22: $block"
    gpath=$(printf '%s\n' "$gline" | sed -n 's/^.* — transcript \(.*\)$/\1/p')
    [ -f "$gpath" ] || fail "the $shape report names #22's transcript at $gpath, which does not exist"
    assert_eq "$p/.pi/issue-loop/items/22/worker-report.md" "$gpath" \
      "and its gate line names the transcript under the loop root's items directory"
  }

  out=$(run_report "$p" --state "$archived") || fail "the report from the archived state failed"
  check_item_paths "in-place" "$inplace"
  check_item_paths "archived" "$out"
  return 0
}

# The report's branch list is a flat list of names, and a name says nothing: the reader cannot tell the
# leftovers from the work. The report asks the same question the action list asks — what does this branch
# carry — and answers it twice: a branch that carries work is an action, a branch that carries nothing is
# named as removable.
case_report_landedBranchesAreNamedAsRemovable() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  git -C "$p" switch -c fix/issue-1-landed >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the landed one (#1)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  git -C "$p" merge --ff-only fix/issue-1-landed >/dev/null 2>&1 || fail "could not merge"
  git -C "$p" switch -c fix/issue-2-work >/dev/null 2>&1 || fail "could not create the branch"
  printf 'the work\n' > "$p/work.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "fix: the work (#2)" >/dev/null 2>&1 || fail "could not commit"
  git -C "$p" push -q origin fix/issue-2-work >/dev/null 2>&1 || fail "could not publish the work branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back"
  init_state "$p" 1 90

  out=$(run_report "$p" 2>&1) || fail "the report failed"
  assert_contains "$out" "landed, removable:" "the report tells the leftovers from the work"
  assert_contains "$out" "fix/issue-1-landed" "the landed branch is named as removable"
  assert_contains "$out" "land fix/issue-2-work" "the branch that carries work is an action"
  assert_not_contains "$out" "land fix/issue-1-landed" "and the landed branch is not an action"
}

# A run's report of what it did is the run's product, and a branch it made is part of it.
case_report_headerAndTableShape() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/report.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out rows
  d=$(scratch); p=$(new_project)
  run_one_item "$p" "$d" >/dev/null || fail "the run failed"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "budget 1 items / 90 min" "the header repeats the budget actually used"
  assert_contains "$out" "base $(git -C "$p" rev-parse HEAD | cut -c1-12)" "the header names the base commit"
  assert_contains "$out" "review on" "the header repeats the flags"
  rows=$(printf '%s' "$out" | grep -c '^| #21 |' || true)
  assert_eq "$(jq -r '.items | length' "$(state_file "$p")")" "$rows" "one table row per recorded item"
  assert_contains "$out" "the fixture has exactly one cause" "the row carries the root cause"
  assert_contains "$out" "branches:" "the report lists the branches"
}

case_report_yieldIsCountedFromState() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rows
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-decision >/dev/null
  run_state "$p" done 22 --result blocked --verdict blocked >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "closed 0 · mis-diagnosed 0 · skipped 1 · blocked 1" "the yield is counted from the state file"
  rows=$(printf '%s' "$out" | grep -c '^| #2' || true)
  assert_eq "2" "$rows" "every recorded item has a row"
  assert_contains "$out" "#21 needs-decision" "a skip is reported with its verdict"
}

# A run that spent without landing said nothing about what the landing cost (issue #1077): the yield line counted how
# the items ended, so `closed 1` read the same for a run that spent 1 Mtok and one that spent 40, and the division was
# left to the reader — the guideline section that owns the line did it by hand for one archived run (44.8 Mtok a
# closure over the four). The figure is the run's own items' tokens over the closures it printed, and this fixture
# knows both numbers: two items of 1 000 000 tokens each, the first closed and the second blocked, so the price of
# the one landing is 2 Mtok and not the closed item's own 1.
case_report_theYieldLinePricesALanding() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/loop/state-run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out line show
  d=$(scratch); p=$(new_project)
  cat > "$d/spend-21.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s21"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"deepseek-v4.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  cat > "$d/spend-22.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s22"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"deepseek-v4.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/spend-21.jsonl" >/dev/null
  run_state "$p" done 22 --result blocked --verdict blocked --wall 43 --events "$d/spend-22.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep 'of which adopted' | head -n 1)
  assert_contains "$line" "closed 1 · mis-diagnosed 0 · skipped 0 · blocked 1" \
    "the endings the line counts are the ones the state records"
  assert_contains "$line" "of which adopted 0 · tokens per landed item 2 Mtok" \
    "the yield line prices the landing: the run's own two items' tokens over its one closure, not the closed item's own"
  show=$(run_state "$p" show) || fail "show failed"
  assert_contains "$show" "of which adopted 0 · tokens per landed item 2 Mtok" \
    "the live show prints the same price beside the same counts, so the two readers of one fact agree"
}

# The price of no landing is no number, and a zero is a number (issue #1077): a figure nobody measured carries the dash
# the report already prints for an unreported spend, so a run that landed nothing does not read as a landing that cost
# nothing. The item this case writes is skipped — it spent, and the run has nothing to divide by.
case_report_aRunThatLandedNothingPricesNoLanding() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/loop/state-run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out line
  d=$(scratch); p=$(new_project)
  cat > "$d/spend-21.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s21"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"deepseek-v4.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-decision --wall 42 --events "$d/spend-21.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep 'of which adopted' | head -n 1)
  assert_contains "$line" "closed 0 · mis-diagnosed 0 · skipped 1 · blocked 0" \
    "the endings the line counts are the ones the state records"
  assert_contains "$line" "tokens per landed item -" \
    "a run that landed nothing prices no landing, in the dash a figure nobody measured carries"
  assert_not_contains "$line" "tokens per landed item 0" \
    "and never as the zero a sum of nothing would read as"
}

# A closure the run did not work is not the closure it did (issue #1065). The state records which one it was
# (`done --adopted yes`, #1064) and the readers have to say it: without the split, a run that landed two branches an
# earlier attempt left prints the same shape as a run that spent on both — `closed 2` and a row reading `done`
# beside the dash a non-reporting provider also prints. The split is read from the recorded field and never derived
# from the spend, so a state that records no adoption keeps today's reading.
case_report_anAdoptedClosureSaysSo() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out row f line
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --change fix-authored --wall 42 >/dev/null
  run_state "$p" done 22 --result done --verdict closed --change fix-adopted \
    --merged-branch fix/issue-22-work --merged-commits 12abc34 \
    --merged-evidence "the change's own tasks" --adopted yes >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  # The line is taken whole rather than matched anywhere in the report: the record's own reading of the same
  # figures stands later in it, so a substring that the crosscheck would also satisfy leaves the yield line free
  # to lose its split unnoticed (the mutation 1065.1 did exactly that).
  line=$(printf '%s\n' "$out" | grep -m1 '^closed ' || true)
  [ -n "$line" ] || fail "no yield line in the report"
  assert_contains "$line" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0 · cut 0 · of which adopted 1" \
    "the yield line splits the adopted closure out of the closures"
  line=$(printf '%s\n' "$(run_state "$p" report)" | grep -m1 '^closed ' || true)
  assert_contains "$line" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0 · cut 0 · of which adopted 1" \
    "the run's own report splits them the same way"
  assert_contains "$(run_state "$p" show)" \
    "progress closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0 · cut 0 · of which adopted 1" \
    "the live show splits the adopted closure out too"
  row=$(printf '%s' "$out" | grep '^| #22 |' || true)
  [ -n "$row" ] || fail "no table row for #22"
  assert_contains "$row" "| adopted |" "an adopted closure's row says adopted, not done"
  row=$(printf '%s' "$out" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "| done |" "the closure this run worked still reads done"
  # A state written before the field existed carries no `adopted` key at all, and it keeps today's reading.
  f=$(state_file "$p")
  jq 'del(.stateDigest) | del(.items[].adopted)' "$f" > "$f.next" && mv "$f.next" "$f"
  out=$(run_report "$p") || fail "the report failed on a state that records no adoption"
  line=$(printf '%s\n' "$out" | grep -m1 '^closed ' || true)
  assert_contains "$line" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0 · cut 0 · of which adopted 0" \
    "a state that records no adoption reports none rather than guessing from the spend"
  row=$(printf '%s' "$out" | grep '^| #22 |' || true)
  [ -n "$row" ] || fail "no table row for #22 without the field"
  assert_contains "$row" "| done |" "and its row reads done, as it did before the field existed"
}

# A falsified item is closed, but not by a change: the run measured that the item's premise does not hold. It is
# counted and listed apart from the closures, so a run that only falsified does not read as a run that
# delivered — and it is not asked for a gate it never had (openspec change
# `falsified-items-close-in-the-loop`).
case_report_misdiagnosedIsCountedApart() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result falsified --verdict falsified \
    --root-cause "the acquire await the item blames" --red-test "12-17 ms, probe reverted" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "closed 0 · mis-diagnosed 1 · skipped 0 · blocked 0" \
    "a falsified item is counted apart from a closure and from a skip"
  assert_contains "$out" "mis-diagnosed: #21 the acquire await the item blames" \
    "and listed with what it falsified"
  assert_not_contains "$out" "re-run the gate for #21" \
    "a falsified item is not asked for a gate it never had"
}

# The run's six counts are one fact, and three readers print it (issue #1537): report.sh derived them in
# six jq expressions, and the state's `show` and own report each re-derived the same six in a jq line of
# their own. Nothing compared them, so a change in one spelling was invisible in the others. The core
# derives them once (`tools/loop/core/Report.java`), and this case asserts each surface prints what the
# core answered on a state carrying one of each outcome.
case_report_theSixCountsHaveOneSpelling() {
  # files: tools/loop/core/ tools/loop/report.sh tools/loop/state.sh tools/loop/state-run.sh tools/loop/state-readers.sh tools/loop/lib.sh tools/pi-child-events.sh tools/tooling.json
  core_ensure
  local p sf counts expected out srep show yield state_line show_line surface_counts closed misdiagnosed skipped blocked cut adopted
  p=$(new_project); sf=$(state_file "$p")
  init_state "$p" 6 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5},{"issue":26,"class":"bug","verdict":"eligible","rank":6}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --change fix-authored >/dev/null || fail "could not record the authored closure"
  run_state "$p" done 22 --result done --verdict closed --change fix-adopted \
    --merged-branch fix/issue-22-work --merged-commits 12abc34 \
    --merged-evidence "the change's own tasks" --adopted yes >/dev/null || fail "could not record the adopted closure"
  run_state "$p" done 23 --result falsified --verdict falsified \
    --root-cause "the mechanism the item blamed" --red-test "the red case" >/dev/null || fail "could not record the falsified item"
  run_state "$p" done 24 --result skipped --verdict needs-decision >/dev/null || fail "could not record the skip"
  run_state "$p" done 25 --result blocked --verdict blocked >/dev/null || fail "could not record the block"
  run_state "$p" done 26 --result cut --verdict cut --stop-reason bound >/dev/null || fail "could not record the cut"

  counts=$(loop_core report --state "$sf" --counts) || fail "the core did not answer the six counts: $counts"
  expected='{"adopted":1,"blocked":1,"closed":2,"cut":1,"misdiagnosed":1,"skipped":1}'
  assert_eq "$expected" "$(printf '%s' "$counts" | jq -cS .)" "the core derives the six counts once: $counts"
  closed=$(printf '%s' "$counts" | jq -r .closed)
  misdiagnosed=$(printf '%s' "$counts" | jq -r .misdiagnosed)
  skipped=$(printf '%s' "$counts" | jq -r .skipped)
  blocked=$(printf '%s' "$counts" | jq -r .blocked)
  cut=$(printf '%s' "$counts" | jq -r .cut)
  adopted=$(printf '%s' "$counts" | jq -r .adopted)
  surface_counts="closed $closed · mis-diagnosed $misdiagnosed · skipped $skipped · blocked $blocked · cut $cut · of which adopted $adopted"

  out=$(run_report "$p") || fail "the report failed"
  yield=$(printf '%s\n' "$out" | grep -m1 '^closed ' || true)
  [ -n "$yield" ] || fail "no yield line in the report"
  assert_contains "$yield" "$surface_counts" "the report prints the counts the core derived: $yield"

  srep=$(run_state "$p" report) || fail "the state report failed"
  state_line=$(printf '%s\n' "$srep" | grep -m1 '^closed ' || true)
  [ -n "$state_line" ] || fail "no yield line in the state report"
  assert_contains "$state_line" "$surface_counts" "the state report prints the counts the core derived: $state_line"

  show=$(run_state "$p" show) || fail "the state show failed"
  show_line=$(printf '%s\n' "$show" | grep -m1 '^progress ' || true)
  [ -n "$show_line" ] || fail "no progress line in the state show"
  assert_contains "$show_line" "progress $surface_counts" "the state show prints the counts the core derived: $show_line"
  return 0
}

# A hold is not a decision, and it is not silence either (issue #1067). The round of 2026-11-24 worked #1064 and
# #1021, each ended at the context ceiling, wrote `status/on-hold` + `agent/needs-shaping` and merged nothing — and
# its owner-facing line read `decisions the owner owes: #908 · #905 · #903`, because that line is built from the
# decision label a hold never writes. So the holds are named on a line of their own, beside the decisions and shaped
# like them, and the line is a request: no decision label is written, no verdict changes and no count moves. Its
# title names no profile value — the word for a hold is one (`tools/tooling.json`'s roles), and a format string is a
# leak — which is why it says "reshape requests" (owner decision C, #1067).
case_report_aReshapeHoldIsNamedBesideTheDecisions() {
  # files: tools/loop/prescreen.sh tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out
  p=$(new_project)
  init_state "$p" 4 90
  # #21 is the shape the item was filed for: a skip whose verdict is a shaping one, carrying no decision label.
  # #22 is the same item met by a later run, which the pre-screen excluded as `held` with the shaping label in its
  # evidence. #23 is an item a person parked by hand — a bare hold with no request in it — and #24 is an escalation,
  # whose label the decisions line already names.
  printf '[{"issue":22,"class":"improvement","verdict":"held","reason":"the item is on hold with no recorded decision (status/on-hold)","evidence":"status/on-hold + agent/needs-shaping"},{"issue":23,"class":"improvement","verdict":"held","reason":"the item is on hold with no recorded decision (status/on-hold)","evidence":"status/on-hold"}]' |
    run_state "$p" queue >/dev/null || fail "the pre-screen's exclusions were refused"
  run_state "$p" done 21 --result skipped --verdict too-wide >/dev/null || fail "the held skip was refused"
  run_state "$p" done 24 --result skipped --verdict needs-diagnosis \
    --decision-label agent/needs-decision >/dev/null || fail "the escalation was refused"
  out=$(run_report "$p") || fail "the report failed"
  assert_eq "#21 · #22" "$(reshape_line "$out")" \
    "the report names the item a bound held for reshaping and the hold a later pre-screen excluded, and neither the parked item nor the escalation"
  assert_eq "#24" "$(decisions_line "$out")" \
    "while the decisions line is the one it was: a hold asks no question and spends no slot of the cap"
}

case_report_escalatedSkipNamesTheLabelWritten() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out line log named escalated
  d=$(scratch); p=$(new_project)
  # Two candidates, one budget slot: the queue never empties, so the run's own second pre-screen pass —
  # which would re-exclude the worked item on its branch — cannot supply the report's list by accident.
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  stub_write "$d" 'LOOP-VERDICT: skipped
LOOP-SKIP-VERDICT: needs-diagnosis
LOOP-ROOT-CAUSE: two mechanisms explain the symptom
LOOP-RED-TEST: Demo#case was never reached' 'VERDICT: PASS'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  log=$(cat "$GH_STUB_RECORD")
  assert_eq "needs-diagnosis" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" \
    "the verdict the worker chose is not the decision label"
  assert_contains "$log" "agent/needs-decision" "the escalation wrote the decision label on #21"
  line=$(decisions_line "$out")
  assert_eq "#21" "$line" "the report names the item the run escalated, not the verdict it chose"
  # …and the two agree by construction: one item awaiting a decision in the report, one item escalated in
  # the tracker. On HEAD the report said `none` while the label had just been written.
  named=$(printf '%s' "$line" | tr ' ' '\n' | grep -c '^#' || true)
  escalated=$(printf '%s' "$log" | grep -c 'agent/needs-decision' || true)
  assert_eq "$escalated" "$named" "the report names as many decisions as the run escalated"
}

case_report_failedReviewEscalationIsNamed() {
  # files: tools/loop/tests/fixtures/scenarios/ tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p out line
  d=$(scratch); p=$(new_project)
  export GH_STUB_DIR; GH_STUB_DIR=$(scenario two)
  # Two failed review rounds end the item blocked — its verdict is `blocked`, and the label written is the
  # decision label (the state verdict names neither). The rounds are bought by the finding the report names.
  stub_write "$d" "$STUB_WORKER_REPORT" 'BLOCKING: the change leaves its own spec scenario unexercised
LOOP-BLOCKING: 1
VERDICT: FAIL'
  out=$(run_loop "$p" --items 1 --minutes 90 --review on 2>&1) || fail "the run itself failed"
  assert_eq "blocked" "$(jq -r '.items[0].verdict' "$(state_file "$p")")" "the recorded verdict is blocked"
  assert_contains "$(cat "$GH_STUB_RECORD")" "agent/needs-decision" "the run escalated the item"
  assert_eq "#21" "$(decisions_line "$out")" "the report names the blocked item as a decision owed"
}

case_report_aVerdictAloneIsNoEscalation() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null
  run_state "$p" done 22 --result skipped --verdict needs-diagnosis --decision-label agent/needs-decision >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  line=$(decisions_line "$out")
  assert_eq "#22" "$line" "only the item whose escalation recorded the label is listed"
  assert_not_contains "$line" "#21" "a verdict alone names no decision"
}

# `--state` reports on a state the next run replaced, so what a finished run attempted, spent and recorded as
# its end is still readable afterwards; without it the report is the run in place, as before (issue #207).
case_report_archivedStateIsReported() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p archived out
  p=$(new_project)
  init_state "$p" 4 480
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result skipped --verdict needs-diagnosis --decision-label agent/needs-decision >/dev/null
  run_state "$p" stop "queue empty" >/dev/null || fail "stop failed"
  archived="$(dirname "$(state_file "$p")")/runs/$(run_state "$p" get run.startedAt).json"

  # the later run that used to destroy the record of the one above
  init_state "$p" 1 30
  out=$(run_report "$p" --state "$archived") || fail "report --state failed"
  assert_contains "$out" "budget 4 items / 480 min" "the archived run's own budget is reported"
  assert_contains "$out" "closed 0 · mis-diagnosed 0 · skipped 1 · blocked 0" "the archived run's counters are reported"
  assert_contains "$out" "stop: queue empty" "the archived run's stop reason is reported"
  assert_contains "$out" "| #21 |" "the archived run's item is tabled"
  assert_contains "$out" "#21 needs-diagnosis" "the archived run's skip is reported"

  out=$(run_report "$p") || fail "the default report failed"
  assert_contains "$out" "budget 1 items / 30 min" "without --state the report is still the run in place"

  # a relative name is relative to the project, and `--json` reports the same file
  out=$(run_report "$p" --state ".pi/issue-loop/runs/$(basename "$archived")") || fail "report --state with a relative name failed"
  assert_contains "$out" "budget 4 items / 480 min" "a relative --state is resolved against the project"
  out=$(run_report "$p" --json --state "$archived") || fail "report --json --state failed"
  assert_contains "$out" '"budgetLeft":3' "--json reports the state --state named"
}

# The budget left subtracts one run's spend from that same run's budget. A state whose window closed without a
# recorded stop cannot describe the tree it is read in — the measured case was a later 30-minute run that had
# re-initialised the file, reported as `budget left -421 min` about a 480-minute run (issue #207) — so the line
# names whose numbers these are instead of printing an impossible one.
case_report_impossibleBudgetNamesAnotherRun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf started deadline started_at deadline_at out
  p=$(new_project); sf=$(state_file "$p")
  init_state "$p" 2 30
  # the run's window closed 423 minutes ago and it recorded no stop: what the clock says now is not its spend
  started=$(( $(date +%s) - 27120 ))
  deadline=$(( started + 1800 ))
  started_at=$(date -u -d "@$started" +%Y-%m-%dT%H:%M:%SZ)
  deadline_at=$(date -u -d "@$deadline" +%Y-%m-%dT%H:%M:%SZ)
  jq --argjson started "$started" --argjson deadline "$deadline" \
     --arg startedAt "$started_at" --arg deadlineAt "$deadline_at" \
     '.run.startedEpoch = $started | .run.deadlineEpoch = $deadline
      | .run.startedAt = $startedAt | .run.deadlineAt = $deadlineAt | del(.run.stop)' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not write the stale state"

  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "budget left unknown: these numbers belong to another run — its window closed at $deadline_at and it recorded no stop" \
    "an impossible budget names the run its numbers belong to"
  assert_not_contains "$out" "budget left -" "no negative budget is printed"

  # The guard is the missing stop, not the closed window: the same run, having recorded that it ended 25 minutes
  # into its window, reports its own numbers however long ago that was.
  jq --arg at "$(date -u -d "@$((started + 1500))" +%Y-%m-%dT%H:%M:%SZ)" '.run.stop = {reason: "queue empty", at: $at}' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not record the stop"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "budget left 2 items / 5 min" "a run that recorded its end reports its own numbers"
}

# A run that was killed cannot record why it ended, so the report has to tell it apart from a run that is
# going: no budget left is printed for it — the clock since its start is not its spend any more — and its
# stop line names the process that is not running (measured 2026-10-22: the run killed at 19:19 left a
# state that read `not stopped — the run is still going` with 217 minutes of budget left).
case_report_aKilledRunIsNotALiveRun() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out dead
  p=$(new_project); sf=$(state_file "$p")
  dead=999999999
  init_state "$p" 2 90
  # the state names the process that wrote it, and that process is not running any more
  jq --argjson pid "$dead" '.run.ownerPid = $pid' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf" ||
    fail "could not write the state"

  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_not_contains "$out" "the run is still going" "a killed run is not a run that is going"
  assert_contains "$out" "is gone" "the report names the state whose process is not running"
  assert_contains "$out" "$dead" "and names the process"
  assert_not_contains "$out" "budget left 2 items" "a killed run prints no budget left"

  # A run that recorded its end is that run's own report, however long ago it ended.
  run_state "$p" stop "queue empty" >/dev/null || fail "the stop could not be recorded"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  assert_contains "$out" "stop: queue empty" "a run that recorded its end reports its own end"
  assert_not_contains "$out" "is gone" "and is not called a run that is gone"
}

# The table has to answer the run's own questions on its own (#208): how did each item end — the verdict and,
# when the result is not a closure, the item's own recorded reason — and what did it cost, read from the wall
# time `done --wall` already recorded. Both facts were in the state and printed nowhere. The spend columns
# (`tools`, `tokens`, `context`, #211) are appended after the wall time, and this case keeps the shape of the
# row honest: the earlier columns stay where they were.
case_report_wallTimeAndReasonInTheTable() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out header row_done row_blocked row_muted
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 754 \
    --gate "tests=1 failures=0" --root-cause "the fixture has exactly one cause" >/dev/null
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason refused \
    --note "two mechanisms explain the symptom" --decision-label agent/needs-decision >/dev/null
  run_state "$p" done 23 --result blocked --verdict blocked \
    --note "no mechanism caused this one" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  header=$(printf '%s\n' "$out" | grep '^| issue |' || true)
  assert_contains "$header" "| wall |" "the table has a column for the item's wall time"
  assert_contains "$header" "| reason |" "and one for the reason a non-done result carries"
  assert_contains "$header" "| stop |" "and one for the mechanism a block stopped on (issue #280)"
  row_done=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_blocked=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  row_muted=$(printf '%s\n' "$out" | grep '^| #23 |' || true)
  [ -n "$row_done" ] || fail "no table row for #21"
  assert_contains "$row_done" "12m34s" "754 s is printed as the item's wall time"
  assert_contains "$row_done" "| done |" "and the row still says how the item ended"
  assert_contains "$row_blocked" "two mechanisms explain the symptom" "the blocked item's own reason is printed"
  assert_contains "$row_blocked" "| blocked |" "beside its outcome"
  # The mechanism is a column of its own, so the spend beside it is totalled by mechanism without reading the
  # note: a closure has none, a block names the one that stopped it, and a block neither mechanism caused has
  # none. Each of the three is read from column 15 itself — the round-1 assertion for the closure's `-` matched
  # the *reason* column, which prints `-` for every closure, so the stop column was never read (issue #280,
  # review round 1).
  assert_eq "refused" "$(table_cell "$row_blocked" 15)" \
    "the mechanism that stopped the block is in a column of its own"
  assert_eq "-" "$(table_cell "$row_done" 15)" "while a closure's stop column prints -"
  assert_eq "-" "$(table_cell "$row_muted" 15)" \
    "and a block no mechanism caused prints - there too"
  assert_eq "blocked" "$(table_cell "$row_muted" 13)" "that row is still a block"
  assert_eq "no mechanism caused this one" "$(table_cell "$row_muted" 14)" \
    "whose reason is its own note, so - in the stop column is not a row without a reason"
  # Twenty columns, so twenty-one separators: the wall, the reason and the three spend columns were added, then
  # the block's mechanism, then the band an item's spend is read against (issue #662), then the shape it spent it
  # in (#757), then the reads it repeated (#814), then the ending of the round the run cut (#923), then the model
  # the worker ran in (#972), and nothing was dropped. The row keeps its shape with the new column, and the block
  # neither mechanism caused has the same shape as the others.
  assert_eq "21" "$(printf '%s' "$row_done" | grep -o '|' | wc -l | tr -d ' ')" \
    "the row keeps its twenty columns"
  assert_eq "21" "$(printf '%s' "$row_blocked" | grep -o '|' | wc -l | tr -d ' ')" \
    "the blocked row has the same shape"
  assert_eq "21" "$(printf '%s' "$row_muted" | grep -o '|' | wc -l | tr -d ' ')" \
    "and so does a block no mechanism caused"
}

# The per-item table priced an item's spend without naming the model that produced it (issue #972): the state already
# records the pair (`metrics.roleModels.worker`, a `{model: tokens}` object the role tallies are split by), so the row
# a reader compares against another row must carry it. The item this case writes answered on two worker models, and
# the column names the one with the most tokens followed by how many further models the item used —
# `deepseek-v4.1-flash +1` — because a run whose worker role spanned three models otherwise reads as one budget.
case_report_theItemTableNamesTheSessionModel() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out row
  d=$(scratch); p=$(new_project)
  cat > "$d/models.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"deepseek-v4.1-flash","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":500000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":61,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 61 --result done --verdict closed --wall 42 --events "$d/models.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roleModels.worker["deepseek-v4.1-flash"]' "$f")" \
    "each worker model is recorded under the tokens it produced"
  assert_eq "500000" "$(jq -r '.items[0].metrics.roleModels.worker["mimo-v2.6-flash"]' "$f")" \
    "so the pair the column reads is on disk before the table is printed"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$(printf '%s\n' "$out" | grep '^| issue |' || true)" "| model |" \
    "the header names the column, so a reader knows what the figure beside the spend is (issue #972)"
  row=$(printf '%s\n' "$out" | grep '^| #61 |' || true)
  [ -n "$row" ] || fail "no table row for #61"
  assert_eq "deepseek-v4.1-flash +1" "$(table_cell "$row" 20)" \
    "the row names the worker's model with the most tokens and how many further models it used"
}

# An archived state written before the field existed carries no `metrics.roleModels`: the model column prints `-`
# there, never a zero and never a guessed name, exactly as every other unreported figure does (issue #972).
case_report_aStateWithNoModelPrintsADash() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out row
  d=$(scratch); p=$(new_project)
  cat > "$d/one.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/62/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":62,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 62 --result done --verdict closed --wall 42 --events "$d/one.jsonl" >/dev/null
  f=$(state_file "$p")
  jq 'del(.stateDigest) | del(.items[].metrics.roleModels)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the model was recorded"
  row=$(printf '%s\n' "$out" | grep '^| #62 |' || true)
  [ -n "$row" ] || fail "no table row for #62"
  assert_eq "-" "$(table_cell "$row" 20)" \
    "a state that predates the field prints - in the model column, not a guess"
}

# A provider that does not report usage leaves zeros in the stream, and a zero printed as a figure reads as a
# measurement nobody made: the row says `-` where nothing was reported. The event stream in this case is a
# complete turn whose usage is zero, which is what a non-reporting provider leaves behind (issue #211).
case_report_zeroUsagePrintsDashNotZero() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p row
  d=$(scratch); p=$(new_project)
  cat > "$d/zero.jsonl" <<'JSONL'
{"type":"message_update","usage":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"totalTokens":0,"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"total":0}},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"a"}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/zero.jsonl" >/dev/null
  row=$(run_report "$p" | grep '^| #21 |' || true)
  [ -n "$row" ] || fail "no table row for #21"
  assert_contains "$row" "| 42s | - | - | - | done |" \
    "a turn whose usage is zero prints -, never a zero that reads as a measurement"
  assert_not_contains "$row" "=0" "no zero is printed as a count"
  assert_not_contains "$row" "in=0" "nor as a token figure"
  # An item recorded with no event file at all says the same, because absence and a zeroed stream are one
  # answer: nothing was measured.
  init_state "$p" 2 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 >/dev/null
  row=$(run_report "$p" | grep '^| #22 |' || true)
  assert_contains "$row" "| 42s | - | - | - | done |" "an item with no event stream prints the same three dashes"
}

# The tail is what the caller acts on (#208): an owed decision with the question the run wrote, and every
# branch that carries a patch the base does not have, named with the item that owns it. `none` may not stand
# in for a branch that carries work.
case_report_actionsNameDecisionAndBranch() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block
  p=$(new_project)
  init_state "$p" 2 90
  # A branch of the run's own shape, one commit ahead of the state's base — the work a finished attempt
  # left behind and the caller has to land or drop.
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not create the attempt branch"
  git -C "$p" push -q origin fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not publish the attempt branch"
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked \
    --note "two mechanisms explain the symptom" --decision-label agent/needs-decision >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 100 --change fix-demo \
    --gate "tests=1 failures=0" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_contains "$block" "decide #21" "the escalated item is an action of its own"
  assert_contains "$block" "two mechanisms explain the symptom" "carrying the question the run wrote beside it"
  assert_contains "$block" "land fix/issue-21-two-mechanisms" "the branch that carries unmerged work is named"
  assert_contains "$block" "1 commit(s)" "with what it carries"
  assert_contains "$block" "item #21" "and the item that owns it"
  assert_not_contains "$block" "none — no decision" "a branch carrying a commit is never hidden behind none"
}

# The reader's first question is how much of what kind awaits them (#973): the run of 2026-11-18T22:18:25Z printed 19
# numbered rows for 11 items and no line said 9 of them were landings. The header counts the rows the list itself
# prints — the same reading, not a second classification — and the rows keep their order and their text.
case_report_theActionListLeadsWithItsCounts() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block header decide land resume worktree
  p=$(project_with_every_action_class)
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  header=$(printf '%s\n' "$block" | sed -n '1p')
  decide=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. decide ' || true)
  land=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. land ' || true)
  resume=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. resume ' || true)
  worktree=$(printf '%s\n' "$block" | grep -c '^ *[0-9][0-9]*\. keep or remove the worktree ' || true)
  assert_eq "1" "$decide" "the state's one escalation is a decide row"
  assert_eq "1" "$land" "the branch ahead of the base is a land row"
  assert_eq "1" "$resume" "the item a bound cut is a resume row"
  assert_eq "$decide" "$(printf '%s\n' "$header" | sed -n 's/.*decide \([0-9][0-9]*\).*/\1/p')" \
    "the header's decide figure is the number of decide rows the list prints"
  assert_eq "$land" "$(printf '%s\n' "$header" | sed -n 's/.*land \([0-9][0-9]*\).*/\1/p')" \
    "and its land figure is the number of land rows"
  assert_eq "$resume" "$(printf '%s\n' "$header" | sed -n 's/.*resume \([0-9][0-9]*\).*/\1/p')" \
    "and its resume figure is the number of resume rows"
  assert_eq "$worktree" "$(printf '%s\n' "$header" | sed -n 's/.*worktree \([0-9][0-9]*\).*/\1/p')" \
    "and its worktree figure is the number of worktree rows"
  assert_contains "$header" "#21" "the counts name the first issue of the class beside their figure"
  assert_contains "$(printf '%s\n' "$block" | sed -n '2p')" ". decide #21" \
    "and the list below the header is unchanged, row for row, with its first row first"
}

# `--actions` is the list on its own (#973): a caller who has read the report once wants the list again after acting
# on part of it, and the flag is a flag on the call rather than a second report — the block it prints is the block
# the default output carries, line for line.
case_report_theFullActionListIsPrintedOnRequest() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out expected
  p=$(project_with_every_action_class)
  expected=$(actions_block "$(run_report "$p")" | sed -n '2,$p')
  out=$(run_report "$p" --actions) || fail "the report failed with --actions"
  assert_contains "$out" "decide #21" "the numbered list is what the flag prints"
  assert_not_contains "$out" "actions the caller owes" "and no counts line, which belongs to the default output"
  assert_not_contains "$out" "agent-issue-loop" "nor the report's header"
  assert_not_contains "$out" "source: the state file" "nor the table below it"
  assert_eq "$expected" "$out" "and the list it prints is the one the default report carries, line for line"
}

# The action list is read from what a branch carries, and a branch whose every patch the base carries carries
# nothing to land: naming it sends a person to delete a leftover that needs no decision at all (#228).
case_report_landedBranchIsNoAction() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block branch base
  p=$(new_project)
  init_state "$p" 1 90
  branch=$(landed_branch "$p" 21 landed)
  base=$(git -C "$p" rev-parse main)
  run_state "$p" init --items 1 --minutes 90 --base "$base" >/dev/null || fail "init failed"
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_not_contains "$block" "land $branch" "a branch whose patches are in the base is not an action"
  assert_contains "$block" "none — no decision" "the action list says none, because there is nothing to land"
}

# An item a merge refused is the one block whose work is finished and whose landing is a command (issue #863): the
# run recorded `stopReason: unmergeable` and its refusal beside it, and the report printed the item's `decide` line
# — the refusal quoted verbatim — so the caller was handed a decision and neither the branch, nor what it carries,
# nor the command that lands it, nor the paths the refusal named. Measured on the run of 2026-11-11T20:36:10Z,
# action 1 for #859: 5 commits on `fix/issue-859-the-answer-s-shape-has-a-second-home-and`, a green gate and a
# `PASS` review, and no line a person could run.
case_report_anUnmergeableItemNamesItsLanding() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block line21 line22 line23
  p=$(new_project)
  init_state "$p" 3 90
  # A branch of the run's own shape, one commit ahead of the state's base, whose merge the tree refused over a
  # dirty tree — the shape #859's own note carries, the refusal naming each path it saw.
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-21-two-mechanisms >/dev/null 2>&1 || fail "could not create the attempt branch"
  # A branch that carries nothing the base does not already have, because the only count a caller may read is one
  # that was measured: a `0` here would read as work nobody owes.
  git -C "$p" branch fix/issue-23-already-on-the-base HEAD~1 >/dev/null 2>&1 ||
    fail "could not create the branch the base already carries"
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --note "the branch fix/issue-21-two-mechanisms could not be merged onto the base, so the item is not closed on a fix the tree does not have — the project tree is not clean — refusing to merge fix/issue-21-two-mechanisms onto the base:\n M demo.txt\n?? docs/left-behind.md" \
    --decision-label agent/needs-decision >/dev/null
  # The other shape the record carries: the refusal named a branch the tree no longer holds, so there is no count
  # to print and a zero would read as work nobody owes.
  run_state "$p" done 22 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --note "the branch fix/issue-22-gone could not be merged onto the base, so the item is not closed on a fix the tree does not have — there is no branch fix/issue-22-gone to merge" \
    --decision-label agent/needs-decision >/dev/null
  # The third record: its branch is in this tree and carries nothing the base does not have, and its refusal named
  # no path — the counting arm's zero and the path clause's absence in one line.
  run_state "$p" done 23 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --note "the branch fix/issue-23-already-on-the-base could not be merged onto the base, so the item is not closed on a fix the tree does not have" \
    --decision-label agent/needs-decision >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  line21=$(printf '%s\n' "$block" | grep 'land fix/issue-21-two-mechanisms' || true)
  line22=$(printf '%s\n' "$block" | grep 'land fix/issue-22-gone' || true)
  line23=$(printf '%s\n' "$block" | grep 'land fix/issue-23-already-on-the-base' || true)
  [ -n "$line21" ] || fail "no landing line for the item a merge refused: $block"
  assert_contains "$line21" "1 commit(s) the base does not have" "the refused landing names what its branch carries"
  assert_contains "$line21" "git -C $p merge --ff-only fix/issue-21-two-mechanisms" \
    "and the one command that lands it"
  assert_contains "$line21" " M demo.txt" "the paths the refusal named are printed"
  assert_contains "$line21" "?? docs/left-behind.md" "every one of them, not the first"
  assert_contains "$line21" "git -C $p status --porcelain" "beside the command that lists them now"
  assert_contains "$line21" "item #21" "and the item the branch belongs to"
  assert_eq "1" "$(printf '%s\n' "$block" | grep -c 'land fix/issue-21-two-mechanisms')" \
    "the item is one line, not a second land line beside the branch arm"
  [ -n "$line22" ] || fail "the refusal that named a branch the tree no longer holds is no action of its own"
  assert_contains "$line22" "git -C $p merge --ff-only fix/issue-22-gone" \
    "a branch the tree no longer holds is still named with the command a caller tries"
  assert_contains "$line22" "the branch is not in this tree" "and says so, rather than printing a count of zero"
  assert_not_contains "$line22" "0 commit(s)" "a count nobody measured is not printed as one"
  assert_not_contains "$line22" "status --porcelain" \
    "a refusal that named no path owes no path listing"
  assert_contains "$block" "decide #21" \
    "the escalation the run wrote is the question beside the repair, not a second landing"
  [ -n "$line23" ] || fail "a branch the base already carries is a landing line too: $block"
  assert_contains "$line23" "nothing — the base already carries its patches" \
    "the branch that carries nothing says so"
  assert_contains "$line23" "git -C $p merge --ff-only fix/issue-23-already-on-the-base" \
    "and still names the command a caller tries"
  assert_not_contains "$line23" "status --porcelain" "a refusal that named no path owes no path listing"
  assert_contains "$block" "re-derived from the note" \
    "a state that records no refusal says its landing is re-derived from the note, and not read from a record"
}

# The refused landing is the record the run wrote, not the note it quoted (issue #883). The note is prose the writer
# composed — `run.sh` builds it from the refusal it caught — so a report that reads the branch and the paths back out
# of it prints a landing from a second reading of text, and the run of 2026-11-20T06:12:41Z showed what that costs:
# item #692 recorded `mergeRefused.branch` while its note had been rewritten once, and the landing the report printed
# named a branch the run had not asked to merge. So the state records both halves at the refusal
# (`state.sh done --merge-refused-branch/--merge-refused-path`) and this case gives the note a branch and a path to
# disagree with: what prints is the record.
case_report_theRefusedLandingIsReadFromTheRecord() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block line31
  p=$(new_project)
  init_state "$p" 2 90
  printf 'demo work\n' > "$p/demo.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "demo work" >/dev/null 2>&1 || fail "could not commit in the throwaway repository"
  git -C "$p" branch fix/issue-31-the-branch-the-run-asked-for >/dev/null 2>&1 ||
    fail "could not create the attempt branch"
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result blocked --verdict blocked --stop-reason unmergeable \
    --gate "tests=245 failures=0 errors=0" \
    --merge-refused-branch fix/issue-31-the-branch-the-run-asked-for \
    --merge-refused-path " M demo.txt" --merge-refused-path "?? docs/left-behind.md" \
    --note "the branch fix/issue-31-a-note-the-run-did-not-take could not be merged onto the base, so the item is not closed on a fix the tree does not have — the project tree is not clean — refusing to merge fix/issue-31-a-note-the-run-did-not-take onto the base:\n?? docs/from-the-note.md" \
    --decision-label agent/needs-decision >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  line31=$(printf '%s\n' "$block" | grep 'land fix/issue-31' || true)
  [ -n "$line31" ] || fail "no landing line for the item a merge refused: $block"
  assert_contains "$line31" "git -C $p merge --ff-only fix/issue-31-the-branch-the-run-asked-for" \
    "the branch is the one the record carries, not the one the note happens to name"
  assert_contains "$line31" "1 commit(s) the base does not have" "and what that branch carries"
  assert_contains "$line31" " M demo.txt" "the path the record carries is printed"
  assert_contains "$line31" "?? docs/left-behind.md" "every path the record carries, not the first"
  assert_not_contains "$line31" "a-note-the-run-did-not-take" \
    "the note's branch is not the run's record, and is not printed as if it were"
  assert_not_contains "$line31" "from-the-note" "nor is the note's path"
  assert_not_contains "$line31" "re-derived from the note" \
    "a landing read from the record is no derivation, and the line does not say it is"
  assert_eq "1" "$(printf '%s\n' "$block" | grep -c 'land fix/issue-31')" "the refused item is one line"
  # The two halves are one fact, and the mechanism is what makes them a refusal: a path with no branch names nothing
  # a caller can land, and neither half belongs to an item whose landing was never refused.
  if run_state "$p" done 32 --result blocked --verdict blocked --stop-reason unmergeable \
    --merge-refused-path " M demo.txt" >/dev/null 2>&1; then
    fail "a path recorded with no branch names a refusal nothing identifies"
  fi
  if run_state "$p" done 32 --result done --verdict closed \
    --merge-refused-branch fix/issue-31-the-branch-the-run-asked-for >/dev/null 2>&1; then
    fail "a refusal is recorded beside the mechanism that names it, not on an item whose landing was taken"
  fi
}

# The report's figures come from the state and the record is a second reading of them (#907, D3): the state stays
# the authority, so `--from-events` prints *beside* the figures and never instead of them — and the source line says
# which of the two is which, because a reader who had to guess whether a number came from the record or from the
# state would be reading a report about two documents at once.
case_report_theRecordAndTheStateAgree() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1},{"issue":42,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 41 --result done --verdict closed >/dev/null
  run_state "$p" done 42 --result done --verdict closed >/dev/null
  # The reader asks a record for the fields it names, not for the whole row `events.tsv` declares: a fixture that
  # carried every field of `run-start` would prove the writer's completeness, which `run#` owns.
  rec="$p/.pi/issue-loop/run-events.jsonl"
  printf '{"kind":"run-start","items":2,"minutes":90}\n{"kind":"item-result","issue":41,"result":"done"}\n{"kind":"item-result","issue":42,"result":"done"}\n' > "$rec"
  out=$(run_report "$p" --from-events) || fail "the report failed"
  assert_contains "$out" "source: the state file is the authority" \
    "the report says which reading its figures came from, with the flag given or not"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c '^record:' || true)" \
    "an agreeing record adds no line — the claim is that a healthy run prints none"
  assert_contains "$out" "closed 2 " "the state's own count is still printed as the figure it always was"
}

# A difference is named, not summarised (#907, D4): a totals-only line sends a reader through the item table to find
# which item went missing, so each figure gets its own line carrying both numbers, and the item the record lacks is
# named by number. The report exits 0 — the difference is a fact about the record, not a refusal of the report.
case_report_aDifferenceIsNamedBesideTheFigures() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out lines rec
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1},{"issue":42,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 41 --result done --verdict closed >/dev/null
  run_state "$p" done 42 --result done --verdict closed >/dev/null
  rec="$p/.pi/issue-loop/run-events.jsonl"
  printf '{"kind":"run-start","items":2,"minutes":90}\n{"kind":"item-result","issue":41,"result":"done"}\n' > "$rec"
  out=$(run_report "$p" --from-events) || fail "the report failed on a record that disagrees"
  lines=$(printf '%s\n' "$out" | grep '^record:' || true)
  assert_contains "$lines" "record: closed 1 · the state says 2 — the record lacks #42" \
    "the difference names both numbers and the item the record lacks"
  assert_eq "1" "$(printf '%s\n' "$lines" | grep -c . || true)" \
    "one difference is one line: the figures that agree print nothing"
  assert_contains "$out" "closed 2 " "the figure below the line is still the state's, not the record's"
}

# An absent record is said to be absent (#907, spec: never counted as agreement): a report that stayed silent about a
# record it could not read would be claiming agreement it never checked, and silence is exactly what an agreeing
# record prints — so the two states would be indistinguishable.
case_report_aRunWhoseRecordIsAbsentSaysSo() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out rec
  p=$(new_project)
  init_state "$p" 1 90
  printf '[{"issue":43,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 43 --result done --verdict closed >/dev/null
  rec="$p/.pi/issue-loop/run-events.jsonl"
  rm -f "$rec" "$rec.1"
  out=$(run_report "$p" --from-events) || fail "the report failed on a run with no record"
  assert_contains "$out" "record: absent" "the report says the record is absent"
  assert_contains "$out" "$rec" "and names the path it looked at, so the reader can look at it too"
  assert_not_contains "$out" "the state says" "no figure is cross-checked, so no difference is claimed either"
  assert_contains "$out" "closed 1 " "the state's figures are printed all the same — the record is never the authority"
}

# An action list is empty only when the state and git say so — and it says it, rather than leaving the
# question unanswered by omission.
case_report_emptyRunSaysNone() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block lines
  p=$(new_project)
  init_state "$p" 1 90
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_contains "$block" "actions the caller owes:" "the action list is printed even when it is empty"
  assert_contains "$block" "none — no decision" "and says none, with what that covers"
  lines=$(printf '%s\n' "$block" | grep -c . || true)
  assert_eq "2" "$lines" "the heading and the one word, not an omitted section"
}

# A run's spend has a band it can be read against (issue #662): the report printed an item's tokens, its largest
# context and a run-level total, and held no bound against any of them, so an item that cost twice what it used to
# read exactly like a healthy one — over the archive the per-item median doubled from 9.51 M to 18.30 M tokens in
# three days and no report said a word. `LOOP_ITEM_TOKENS_WARN` records the band, an item above it carries how far
# above it is in a column of its own, and the run-level line names the items. It is a **warning, never a stop**:
# a bound that ended an item would trade a measurement for a refusal and would fire hardest on the items that were
# hardest to land, so both items here keep the outcome their work earned.
case_report_anItemOverTheTokenBoundIsFlagged() {
  # files: tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out row_over row_under
  d=$(scratch); p=$(new_project)
  # The band is a recorded value, so the case measures against one of its own rather than following the project's.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_ITEM_TOKENS_WARN=.*/LOOP_ITEM_TOKENS_WARN=1000000/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # 2 500 000 tokens = input 100 000 + output 200 000 + cacheRead 2 200 000, which is 2.5x the bound.
  cat > "$d/over.jsonl" <<'JSONL'
{"type":"message_update","usage":{"input":100000,"output":200000,"cacheRead":2200000,"cacheWrite":0,"cost":{"total":0}}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  # 230 000 tokens, well below the bound.
  cat > "$d/under.jsonl" <<'JSONL'
{"type":"message_update","usage":{"input":10000,"output":20000,"cacheRead":200000,"cacheWrite":0,"cost":{"total":0}}}
{"type":"turn_end","message":{"role":"assistant","content":[]},"toolResults":[]}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/over.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/under.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "over the item token bound (1000000 tokens): #21 2.5x" \
    "the run names the item above the bound and how far above it is"
  assert_not_contains "$(printf '%s\n' "$out" | grep '^over the item token bound' || true)" "#22" \
    "and the item below it is not named"
  row_over=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_under=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  [ -n "$row_over" ] || fail "no table row for #21"
  assert_eq "2.5x" "$(table_cell "$row_over" 16)" \
    "the row above the bound says how far above it is, in a column of its own"
  assert_eq "-" "$(table_cell "$row_under" 16)" "and a row below it prints -, not a zero"
  assert_contains "$out" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0" \
    "the bound is a warning: both items keep the outcome their work earned"
  # A project that records no band flags nothing, and the line says the flag is off rather than `none` — which
  # would read as a measurement nobody made, the rule the spend columns already follow for an unreported figure.
  sed -e 's/^LOOP_ITEM_TOKENS_WARN=.*/LOOP_ITEM_TOKENS_WARN=0/' "$conf" > "$d/off.conf"
  export LOOP_CONF="$d/off.conf"
  out=$(run_report "$p") || fail "the report failed with the bound off"
  assert_contains "$out" "over the item token bound: off" "a bound of 0 is off, and the report says so"
  row_over=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  assert_eq "-" "$(table_cell "$row_over" 16)" "and no row is flagged by a bound that is off"
}

# The bound's rate is a figure the report names (issue #809): the run of 2026-11-06 21:19Z ended 2 of its 11 items at
# `LOOP_ITEM_CONTEXT_MAX` — 18 % of what it attempted, 36 Mtok spent with nothing landed — and every report printed
# those two items as one more `cut` and the rate on no line, so a run that hits the bound five times as often as the
# archive read exactly like a healthy one. The line is the run's rate beside the archive's and the items the bound
# ended named with what each kept. It counts the **result** and not one mechanism field (measured 2026-11-10): `cut`
# exists for exactly one reason — a bound the run enforces ended a phase of the item — while `stopReason: bound` is kept
# off a round a review bound ended, so a run whose cuts were all review rounds printed `0 of N` with its items being
# thrown away (2026-11-10, two of the day's three runs). The denominator is every item, and the archive is read the
# same way, over the `blocked` + `bound` pair a record written before `cut` existed carries beside the `cut` ones.
case_report_theBoundRateIsNamed() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p q out line
  d=$(scratch); p=$(new_project)
  init_state "$p" 12 90
  printf '[{"issue":21,"class":"improvement","verdict":"eligible","rank":1},{"issue":22,"class":"improvement","verdict":"eligible","rank":2},{"issue":23,"class":"improvement","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  # Three items the bound ended: #21 kept a patch carrying three files, #22 kept none, and #23 lost a review round to
  # its own reading bound — the shape whose record names no mechanism (a spec requirement keeps `stopReason` off a
  # round the run ended), which the line counted as no hit until 2026-11-10 while the item was in fact thrown away.
  for i in 1 2 3 4 5 6 7; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d/seven.jsonl"
  for i in 1 2 3 4 5; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d/five.jsonl"
  for i in 1 2 3; do printf '{"type":"turn_end","message":{"role":"assistant"}}\n'; done > "$d/three-turns.jsonl"
  printf -- '--- /dev/null\n+++ b/a.txt\n@@ -0,0 +1 @@\n+x\n--- /dev/null\n+++ b/b.txt\n@@ -0,0 +1 @@\n+y\n--- /dev/null\n+++ b/c.txt\n@@ -0,0 +1 @@\n+z\n' > "$d/three.patch"
  run_state "$p" done 21 --result cut --stop-reason bound --wall 42 --events "$d/seven.jsonl" \
    --leftover "$d/three.patch" >/dev/null
  run_state "$p" done 22 --result cut --stop-reason bound --wall 42 --events "$d/five.jsonl" >/dev/null
  run_state "$p" done 23 --result cut --wall 42 --events "$d/three-turns.jsonl" \
    --review-verdict cut-short >/dev/null
  for i in 31 32 33 34 35 36 37 38 39; do
    run_state "$p" done "$i" --result done --verdict closed --wall 10 >/dev/null
  done
  # The archive: one finished run of 20 items — 3 ended at the bound, 14 recorded a mechanism and none, 3 written
  # before the field existed — and one older run of 5 items that carries no mechanism at all.
  mkdir -p "$p/.pi/issue-loop/runs" || fail "could not create the runs directory"
  jq -nc '{run:{items:20}, items: ([range(1;4) | {issue:(100 + .), stopReason:"bound"}]
                                 + [range(4;18) | {issue:(100 + .), stopReason:null}]
                                 + [range(18;21) | {issue:(100 + .)}])}' \
    > "$p/.pi/issue-loop/runs/2026-11-01T00:00:00Z.json" || fail "could not write the archive's first run"
  jq -nc '{run:{items:5}, items: [range(1;6) | {issue:(200 + .)}]}' \
    > "$p/.pi/issue-loop/runs/2026-11-02T00:00:00Z.json" || fail "could not write the archive's second run"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$out" "bound: 3 of 12 items (25.0 %)" \
    "the run's rate, over the items it attempted, counts every item a bound ended"
  assert_contains "$out" "archive: 3 of 25 items a bound ended (12.0 %)" \
    "beside the archive's, over every archived record and not only the ones that name a mechanism"
  line=$(printf '%s\n' "$out" | grep '^bound: [0-9]' || true)
  assert_contains "$line" "#21 7 turns, 3 files" "the item the bound ended is named with what it kept"
  assert_contains "$line" "#22 5 turns" "and one that kept no patch is named with its turns alone"
  assert_contains "$line" "#23 3 turns" \
    "and a round the run ended is a hit too, though its record names no mechanism"
  assert_eq "" "$(jq -r '.items[] | select(.issue == 23) | .stopReason // ""' "$(state_file "$p")")" \
    "the record still keeps stopReason off a round the run ended — the line reads the result, not a second field"
  assert_not_contains "$line" "#31" "an item that closed is not named"
  # A run that hit the bound on nothing prints the zero it measured, and an archive with no finished run prints `-`:
  # a rate over nothing is not a measurement, and `0 %` would read as one.
  q=$(new_project); init_state "$q" 3 90
  for i in 41 42 43; do run_state "$q" done "$i" --result done --verdict closed >/dev/null; done
  out=$(run_report "$q") || fail "the report failed for a run with no bound hit"
  line=$(printf '%s\n' "$out" | grep '^bound: [0-9]' || true)
  assert_contains "$line" "bound: 0 of 3 items (0.0 %)" "a run the bound ended nothing in prints the rate it measured"
  assert_contains "$line" "archive: -" "and an archive with no finished run prints -, not a rate over nothing"
}

# The share of a run's items whose guideline route resolves (issue #1113). #1080 landed the resolution as the gate's C6
# and #1081 landed the line it reads, and neither printed a figure: C6's counts went into the round's own log, which no
# record reads back, so a run that routed every item and a run that routed none printed the same report. The counted
# set is the items whose record names a change carrying a route line — the population #974's 55 % baseline counts — so
# an item that could never resolve one is outside the denominator rather than read as a miss.
case_report_theRouteShareIsPrinted() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line
  p=$(new_project)
  init_state "$p" 3 90
  mkdir -p "$p/guidelines" "$p/openspec/changes/the-route-resolves" "$p/openspec/changes/the-route-does-not"
  printf '# Backlog\n\n## §7e The run reports what it did\n\nthe text of 7e\n' > "$p/guidelines/Backlog.md"
  printf -- '- LOOP-ROUTE: guidelines/Backlog.md §7e\n' > "$p/openspec/changes/the-route-resolves/proposal.md"
  printf -- '- LOOP-ROUTE: guidelines/Backlog.md §99\n' > "$p/openspec/changes/the-route-does-not/proposal.md"
  run_state "$p" done 21 --result done --verdict closed --change the-route-resolves >/dev/null ||
    fail "the item that routes was refused"
  run_state "$p" done 22 --result done --verdict closed --change the-route-does-not >/dev/null ||
    fail "the item whose route does not resolve was refused"
  # The third item names no change at all: it is in neither side of the figure, because nothing it recorded could have
  # resolved a route.
  run_state "$p" done 23 --result done --verdict closed >/dev/null || fail "the item naming no change was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "route: 1 of 2 item(s)" \
    "the numerator is the item whose route resolves and the denominator the two items whose change carries a route"
  assert_contains "$line" "(50.0 %)" "the share of those two is printed beside them"
  assert_contains "$line" "archive: -" "and an archive with no finished run prints -, not a rate over nothing"
}

# The denominator's other half (issue #1113): a change that carries no `LOOP-ROUTE:` line is not a resolution missed, so
# it is outside the count rather than in the numerator's shadow. Counting it as a miss would print a figure that falls
# as the tree heals, which is the one direction the line exists to expose.
case_report_anItemWithNoRouteIsOutsideTheCount() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p q out line
  p=$(new_project)
  init_state "$p" 1 90
  mkdir -p "$p/guidelines" "$p/openspec/changes/no-route-here"
  printf '# Backlog\n\n## §7e The run reports what it did\n' > "$p/guidelines/Backlog.md"
  printf -- '- Related: nothing was routed here\n' > "$p/openspec/changes/no-route-here/proposal.md"
  run_state "$p" done 31 --result done --verdict closed --change no-route-here >/dev/null ||
    fail "the item naming a change with no route line was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "route: 0 of 0 item(s)" "a change carrying no route line is outside the denominator"
  assert_contains "$line" "(-)" "and a share over nothing prints -, not the zero it would read as"

  # A project that names no guideline directory owes no route: the line says why it counts nothing instead of printing
  # a rate, the way C6's own note does.
  q=$(new_project)
  init_state "$q" 1 90
  run_state "$q" done 32 --result done --verdict closed --change anything >/dev/null || fail "the item was refused"
  out=$(run_report "$q") || fail "the report failed for a project with no guideline directory"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "no guideline directory at guidelines" "the absent directory is named beside the dash"
  assert_not_contains "$line" "of 0 item(s)" "and nothing is counted over a directory the tree does not hold"
}

# A landed change is counted from the directory the landing moved it to (issue #1113): the record keeps the change's
# name as the item was started — under the archive's own spelling once it lands — and a reader that looked only for a
# live directory would lose every item that closed to the archive.
case_report_theRouteShareNamesItsDenominator() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line
  p=$(new_project)
  init_state "$p" 1 90
  mkdir -p "$p/guidelines" "$p/openspec/changes/archive/2026-01-01-the-landed-change"
  printf '# Backlog\n\n## §7a Running one item\n\nthe text of 7a\n' > "$p/guidelines/Backlog.md"
  printf -- '- LOOP-ROUTE: guidelines/Backlog.md §7a\n' \
    > "$p/openspec/changes/archive/2026-01-01-the-landed-change/proposal.md"
  run_state "$p" done 41 --result done --verdict closed --change 2026-01-01-the-landed-change >/dev/null ||
    fail "the item whose change is archived was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^route: ' || true)
  assert_contains "$line" "route: 1 of 1 item(s)" "the change the landing archived is counted from its archived copy"
  assert_contains "$line" "(100.0 %)" "and its route, which the document carries, resolves"
}

# The class an archived record ended by is derived on read, and what the derivation cannot decide is printed as its
# own figure (issue #922). 119 of the archive's 179 blocked records name no mechanism — they predate `done
# --stop-reason` — and the analysis pass printed that absence as one class, `unclassified 119`: a dash read as a zero.
# 21 of those 119 are `bound`, decided by the `LOOP-TIMEOUT` sentence their own note quotes, and a record whose note
# names no bound is undecidable — it is in neither the decided classes nor the count of records, because summing it
# into either side invents a class or answers a measurement nobody made. The population is what a class belongs to: a
# closed item is recorded with no class by design.
case_report_theArchivesClassesAreDerivedNotInvented() {
  # files: tools/loop/report.sh tools/loop/lib.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p q out line
  p=$(new_project)
  init_state "$p" 2 90
  mkdir -p "$p/.pi/issue-loop/runs" || fail "could not create the runs directory"
  jq -nc '{run:{items:5}, items:[
      {issue:101, result:"blocked", verdict:"blocked", stopReason:"refused"},
      {issue:102, result:"blocked", verdict:"blocked",
       note:"LOOP-TIMEOUT: the child reached the recorded turn bound of 60 turns (LOOP_CHILD_TURNS_MAX for the worker role) after 60 turn(s) — the run ended it and everything it started"},
      {issue:103, result:"blocked", verdict:"blocked", note:"the worker exited 1 after the gate refused"},
      {issue:104, result:"cut", metrics:{reviewVerdict:"cut-short"},
       note:"LOOP-TIMEOUT: the child reached the recorded turn bound of 110 turns (LOOP_CHILD_TURNS_MAX_REVIEWER) after 110 turn(s)"},
      {issue:105, result:"done", verdict:"closed"}
    ]}' > "$p/.pi/issue-loop/runs/2026-11-01T00:00:00Z.json" || fail "could not write the archived run"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep '^archive classes: ' || true)
  assert_contains "$line" "bound 1" "a record whose note quotes the turn bound is decided, not left unclassified"
  assert_contains "$line" "refused 1" "and a record that recorded its own mechanism keeps it"
  assert_contains "$line" "of 4 blocked or cut record(s): 2 decided, 1 undecidable, 1 ended by a review round, not by the item" \
    "what the derivation decided and what it could not are counted apart, over the records a class belongs to"
  assert_not_contains "$line" "unclassified" "an absence is printed as undecidable, never as a class of its own"
  assert_not_contains "$line" "#105" "a closed record carries no class and is not counted on either side"

  q=$(new_project); init_state "$q" 1 30
  out=$(run_report "$q") || fail "the report failed for a project with no archive"
  line=$(printf '%s\n' "$out" | grep '^archive classes: ' || true)
  assert_contains "$line" "archive classes: -" "a project with no archived run prints -, not a class nobody measured"
}

# Every cost in this loop is turns times context, so the shape a session spent its budget in is a number of its own
# (issue #757): the archive reads 36 825 tool calls in 33 183 turns, 1.11 per turn, at 78 k tokens per turn and 97 %
# cache read — a chain of single-call turns, each re-reading the whole conversation. The state now records the two
# counts it is derived from (`metrics.calls`, `metrics.turns`), the table prints the item's ratio, and the trend
# prints the run's ratio beside the items below `LOOP_ITEM_CALLS_PER_TURN_MIN` — the shape read against a recorded
# floor, the way the token band reads an item's spend against a ceiling. A **warning, never a stop**.
case_report_anItemBelowTheCallsPerTurnFloorIsNamed() {
  # files: tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf f out trend calls_line row_batched row_chained row_empty
  d=$(scratch); p=$(new_project)
  # The floor is a recorded value, so the case measures against one of its own rather than following the project's.
  conf="$d/loop.conf"
  sed -e 's/^LOOP_ITEM_CALLS_PER_TURN_MIN=.*/LOOP_ITEM_CALLS_PER_TURN_MIN=2/' "$LOOP_ENGINE/loop.conf" > "$conf" ||
    fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  # #21 batches: six calls in two turns, 3.0 per turn. #22 is a chain: two calls in four turns, 0.5 per turn.
  cat > "$d/batched.jsonl" <<'JSONL'
{"type":"tool_execution_end","toolCallId":"c1","toolName":"read"}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"read"}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"bash"}
{"type":"turn_end"}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"read"}
{"type":"tool_execution_end","toolCallId":"c5","toolName":"bash"}
{"type":"tool_execution_end","toolCallId":"c6","toolName":"bash"}
{"type":"turn_end"}
JSONL
  cat > "$d/chained.jsonl" <<'JSONL'
{"type":"tool_execution_end","toolCallId":"d1","toolName":"read"}
{"type":"turn_end"}
{"type":"turn_end"}
{"type":"tool_execution_end","toolCallId":"d2","toolName":"read"}
{"type":"turn_end"}
{"type":"turn_end"}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/batched.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/chained.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "6" "$(jq -r '.items[] | select(.issue == 21) | .metrics.calls' "$f")" \
    "the item's tool calls are counted from its event stream"
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 21) | .metrics.turns' "$f")" \
    "and so are its turns, so the ratio is derived from two recorded numbers"
  out=$(run_report "$p") || fail "the report failed"
  # 8 calls in 6 turns is 1.3333…, printed at the two decimals the ratio is read at.
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "calls:  1.33 calls per turn (8 calls / 6 turns)" \
    "the trend prints the run's calls per turn, with the two counts it is derived from"
  calls_line=$(printf '%s\n' "$trend" | grep '^  calls:' || true)
  assert_contains "$calls_line" "below the recorded floor of 2 per turn: #22 0.5" \
    "and names the item below the recorded floor, with its own ratio"
  assert_not_contains "$calls_line" "#21" "while the item above the floor is not named"
  row_batched=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_chained=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  [ -n "$row_batched" ] || fail "no table row for #21"
  assert_eq "3" "$(table_cell "$row_batched" 17)" "the row carries the item's own calls per turn"
  assert_eq "0.5" "$(table_cell "$row_chained" 17)" "in a column appended after the token band"
  assert_contains "$out" "closed 2 · mis-diagnosed 0 · skipped 0 · blocked 0" \
    "the floor is a warning: both items keep the outcome their work earned"
  # A project that records no floor flags nothing, and the line says the floor is off rather than printing
  # `none` — which would read as a measurement nobody made, the rule every spend column keeps. The negative half
  # is half the assertion: a floor that is off names no item, exactly as the token band's own case reads both.
  sed -e 's/^LOOP_ITEM_CALLS_PER_TURN_MIN=.*/LOOP_ITEM_CALLS_PER_TURN_MIN=0/' "$conf" > "$d/off.conf"
  export LOOP_CONF="$d/off.conf"
  out=$(run_report "$p") || fail "the report failed with the floor off"
  assert_contains "$out" "floor off — LOOP_ITEM_CALLS_PER_TURN_MIN records 0, so no item is flagged" \
    "a floor of 0 is off, and the trend says so"
  calls_line=$(printf '%s\n' "$out" | grep '^  calls:' || true)
  assert_not_contains "$calls_line" "#22" "and a floor that is off names no item"
  # A state that recorded no turn prints `-` with its reason, never a zero that reads as a measurement. The run is
  # stopped before the state is replaced: `init` keeps the state it replaces, and a run that ended without recording
  # why is a banner every replacement prints — noise the assertions below would be read through.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result blocked --verdict blocked >/dev/null
  out=$(run_report "$p") || fail "the report failed for a state with no event stream"
  assert_contains "$out" "calls:  - · no item recorded a turn" \
    "an item that reported no turn prints a dash and the reason, not a zero"
  row_empty=$(printf '%s\n' "$out" | grep '^| #31 |' || true)
  [ -n "$row_empty" ] || fail "no table row for #31"
  assert_eq "-" "$(table_cell "$row_empty" 17)" "the column says the same for that item"
  # A state written before this figure existed records tokens for its items and no counts at all, and the dash it
  # prints says so rather than naming a run of items that answered without a tool — the distinction the review
  # rate's dash already makes between "nobody measured" and "this state predates the field". `metrics.tokens` is
  # what such a state holds instead, so the case writes it: the point is the state's shape, not the stream's.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 41 --result done --verdict closed --events "$d/batched.jsonl" >/dev/null
  f=$(state_file "$p")
  jq 'del(.stateDigest)
      | (.items[0].metrics.turns, .items[0].metrics.calls) = null
      | .items[0].metrics.tokens = {input: 1000, output: 100, cacheRead: 500, cacheWrite: 0}' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the figure existed"
  assert_contains "$out" "calls:  - · this state records no calls or turns — it was written before the report read them" \
    "a state that predates the two counts says so, instead of naming a run of items that answered without a tool"
}

# The prompt has told a child since #246 that a path it already read is cited rather than opened again, and #685 capped
# what a repeat is handed over — but no figure counted the repeats, so a child that follows the rule and one that
# ignores it read the same in every report (issue #814). The state now records the count and the characters of the
# repeats' own results (`metrics.dupReads`, `metrics.dupChars`) beside the file reads they are a share of
# (`metrics.reads`), read from the same stream `done` already opens: a read is a call of `ctx_read`/`read` (the pair
# the offline `tools/loop-spend.py` counts), its path the `arguments` of the `toolCall` block, its size the characters
# of the matching `tool_execution_end` result — and a repeat is a path the **session** had already read, because a
# reviewer reading what the worker read is a new conversation and not a second read of a fact the item holds. The row
# carries `repeat/total` in a column appended after the calls-per-turn one, and the trend names the worst item, the
# characters in the repeat results and the rate. A **warning, never a stop**: nothing in the run reads the figure.
#
# What those characters are is the question #831 asks: since #685 the rule replaces a repeat with one line, so the
# stream's figure is either material the child never saw or material it did, and one number cannot say which. So the
# rule writes what it withheld beside the stream (issue #831), the state reads that record into `metrics.withheld`
# (`{reads, chars}`), and the trend prints both halves — the characters in the repeat results and how many of those the
# rule withheld. The record is the sibling of the stream, where `tools/pi-child-events.sh` names it, so the two are the
# same item's by construction.
case_report_anItemRecordsItsRepeatReads() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend reads_line row_repeats row_twice row_none
  d=$(scratch); p=$(new_project)
  # One directory per item, because the rule's record is read from beside the item's own stream: two items in one
  # directory would share one record, and each would be read as having withheld the other's characters.
  mkdir -p "$d/i21" "$d/i22" "$d/i23"
  # #21 reads `a` three times and `b` once in one session, and `a` once more in a second session; #22 reads `a` twice
  # in one session; #23 opens no file at all. The result texts are the sizes the case asserts: 10, 5, 20, 30, 40 and
  # 10, 40 — so #21's repeats hold 50 characters and #22's 40. The records are in the order a real child writes
  # them — `tool_execution_start`, then the `tool_execution_end` that carries the result, then the `turn_end` that names
  # the call — and `c4`'s path is left out of its `start` and named only in its `turn_end`, which is the shape a harness
  # that reports the call only with the turn leaves (the fallback the state reads beside `args`).
  cat > "$d/i21/events.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"tool_execution_start","toolCallId":"c1","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"c2","toolName":"ctx_read","args":{"path":"b"}}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"abcde"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c2","name":"ctx_read","arguments":{"path":"b"}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"c3","toolName":"ctx_read","args":{"path":"a","offset":100}}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"01234567890123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c3","name":"ctx_read","arguments":{"path":"a","offset":100}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"c4","toolName":"read","args":{}}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"read","isError":false,"result":{"content":[{"type":"text","text":"abcdefghijklmnopqrstuvwxyz0123"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c4","name":"read","arguments":{"file_path":"a"}}]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"tool_execution_start","toolCallId":"c5","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"c5","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789012345678901234567890123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c5","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
JSONL
  cat > "$d/i22/events.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"tool_execution_start","toolCallId":"d1","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"d1","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"d1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_start","toolCallId":"d2","toolName":"ctx_read","args":{"path":"a"}}
{"type":"tool_execution_end","toolCallId":"d2","toolName":"ctx_read","isError":false,"result":{"content":[{"type":"text","text":"0123456789012345678901234567890123456789"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"d2","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
JSONL
  cat > "$d/i23/events.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/23/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"content":[{"type":"toolCall","id":"e1","name":"bash","arguments":{"command":"true"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"e1","toolName":"bash","isError":false}
JSONL
  # What the rule wrote beside each stream (issue #831): #21 replaced two repeats of 20 and 30 characters with a
  # 10-character line each and #22 one of 40, so each withheld 30 — 60 of the 90 characters the three repeat results
  # hold. #23's directory holds no record at all, which is the `null` the state keeps apart from a zero.
  printf 'LOOP-TOOL-RESULT-REPEAT: ctx_read chars=20 kept=10\nLOOP-TOOL-RESULT-REPEAT: ctx_read chars=30 kept=10\n' \
    > "$d/i21/tool-result-trims.log"
  printf 'LOOP-TOOL-RESULT-REPEAT: ctx_read chars=40 kept=10\n' > "$d/i22/tool-result-trims.log"
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/i21/events.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/i22/events.jsonl" >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 42 --events "$d/i23/events.jsonl" >/dev/null
  f=$(state_file "$p")
  # The count and its two companions are recorded, not derived at print time: a report that summed the stream itself
  # would have to find it again, and the state is the file every reader already opens.
  assert_eq "5" "$(jq -r '.items[] | select(.issue == 21) | .metrics.reads' "$f")" \
    "the item's file reads are counted from its event stream, read and ctx_read alike"
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 21) | .metrics.dupReads' "$f")" \
    "and a path the session already read is counted as a repeat — the third read of a and the fourth, not the first"
  assert_eq "50" "$(jq -r '.items[] | select(.issue == 21) | .metrics.dupChars' "$f")" \
    "the characters in the repeat results: their own results, not the first read's"
  # The withheld half (issue #831): what the rule's own record says it did not hand the child, read from the file the
  # adapter names beside the stream. Without it the raw volume above is a claim about a context nobody measured.
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 21) | .metrics.withheld.reads' "$f")" \
    "the record beside the stream is read, and its two repeat lines are counted"
  assert_eq "30" "$(jq -r '.items[] | select(.issue == 21) | .metrics.withheld.chars' "$f")" \
    "with the characters withheld: each repeat's own size less the one line that replaced it"
  assert_eq "30" "$(jq -r '.items[] | select(.issue == 22) | .metrics.withheld.chars' "$f")" \
    "and the same for the item that repeated a path once"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .metrics.withheld' "$f")" \
    "an item whose directory holds no record of a repeat records nothing, never a zero"
  # The reviewer's read of `a` is a new conversation, so it is a read and not a repeat: an item total would have
  # counted it, and told the trend the worker's rule had been broken a third time.
  assert_eq "5" "$(jq -r '.items[] | select(.issue == 21) | .metrics.reads' "$f")" \
    "the second session's read of a is counted as a read, so it is in the total the repeats are a share of"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .metrics.dupReads' "$f")" \
    "an item whose stream opened no file records nothing, never a zero"
  out=$(run_report "$p") || fail "the report failed"
  row_repeats=$(printf '%s\n' "$out" | grep '^| #21 |' || true)
  row_twice=$(printf '%s\n' "$out" | grep '^| #22 |' || true)
  row_none=$(printf '%s\n' "$out" | grep '^| #23 |' || true)
  [ -n "$row_repeats" ] || fail "no table row for #21"
  assert_eq "2/5" "$(table_cell "$row_repeats" 18)" "the row carries the item's repeats out of its file reads"
  assert_eq "1/2" "$(table_cell "$row_twice" 18)" "in a column appended after the calls per turn"
  assert_eq "-" "$(table_cell "$row_none" 18)" "and an item that opened no file prints -, not a zero"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  reads_line=$(printf '%s\n' "$trend" | grep '^  reads:' || true)
  [ -n "$reads_line" ] || fail "the trend printed no repeat-reads line"
  # The two figures in one clause (issue #866): the withheld volume is a share of the repeat results it sits beside,
  # because three clauses apart a reader took the second for waste and could not see whether the rule agreed with it.
  assert_contains "$reads_line" \
    "3 of 7 file reads were a second read of a path the session already had (43 %) · 90 chars in the repeat results · 60 chars withheld by the repeat rule (66.7 % of the repeat results) · worst #21 2 of 5" \
    "the trend prints the run's repeats with the two counts they came from, the characters in the repeat results, the characters the rule withheld as a share of those characters (the item's ledger counts across its children, so the share reads how much of the volume the rule agreed with and is no bound on it) and the worst item"
  # …and the raw volume is never called re-injected again: it is either withheld or handed over, and the line says which.
  assert_not_contains "$reads_line" "re-injected" \
    "the trend does not label the repeat results' characters as re-injected, which the rule may have replaced"
  # The share's denominator is the run's own repeat volume, and a state can hold repeats whose results were empty: the
  # clause then says why it carries no share rather than dividing by zero, which would fail the whole report.
  cp "$f" "$f.bak"
  jq '(.items[].metrics.dupChars) = 0' "$f.bak" > "$f"
  out=$(run_report "$p") || fail "the report failed for a state whose repeat results hold no characters"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "60 chars withheld by the repeat rule · the repeat results hold no characters, so the withheld volume is no share of them · worst #21 2 of 5" \
    "a repeat volume of no characters prints its reason instead of a share of it"
  cp "$f.bak" "$f" && rm -f "$f.bak"
  # …and the share is no bound on itself: the withheld volume is the item ledger's and `dupChars` counts a repeat
  # within one session alone, so a path the worker read and the gate child read again is withheld and is no repeat
  # result — a withheld volume larger than the repeat results it is a share of prints the share it is, and a clamp to
  # 100 %, which reads like the sane thing to print, would say the rule withheld no more than the repeats it met
  # (issue #866's requirement; issue #858 is why the ledger spans the children). The fixture states it as a
  # number: #21's repeats are set to 25 characters and #22's to 20, so 45 repeat results sit against the 60 the
  # rule withheld and the share reads 133.3 %.
  cp "$f" "$f.above" && jq '(.items[] | select(.issue == 21) | .metrics.dupChars) = 25
    | (.items[] | select(.issue == 22) | .metrics.dupChars) = 20' "$f.above" > "$f"
  out=$(run_report "$p") || fail "the report failed for a share that reads above 100 %"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "3 of 7 file reads were a second read of a path the session already had (43 %) · 45 chars in the repeat results · 60 chars withheld by the repeat rule (133.3 % of the repeat results) · worst #21 2 of 5" \
    "a withheld volume larger than the repeat results it is a share of prints the share it is, not one cut at 100 %"
  cp "$f.above" "$f" && rm -f "$f.above"
  # A state written by the run that counted the repeats and before this one holds the count and not the withheld
  # volume: the dash and its reason, never a zero the run did not measure.
  jq 'del(.items[].metrics.withheld)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the withheld figure existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "90 chars in the repeat results · the withheld share of the repeat rule is unrecorded — this state predates the figure · worst #21 2 of 5" \
    "a state that predates the withheld figure prints the dash and its reason rather than a zero"
  # Two states that print a dash and its reason instead of a zero — the rule every spend figure keeps. `del` removes
  # the three keys, which is the shape a state written before this figure has; the second state is of this era and
  # simply met a run whose items opened no file.
  jq 'del(.items[].metrics.reads, .items[].metrics.dupReads, .items[].metrics.dupChars)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the figure existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "- · this state records no repeat reads — it was written before the report counted them" \
    "a state that predates the three figures says so, instead of naming no repeats"
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --events "$d/i23/events.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run that opened no file"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" "- · no item recorded a file read" \
    "and a run of items that answered without opening a file prints the other dash"
}

# A repeat the rule counted was a number nobody recorded (issue #925): the rule writes a line per second read of a path
# one child was handed, and the stream cannot say it — the stream holds the tool's answer, not the read the rule answered
# — so `state.sh` reads the record beside the item's stream into `metrics.repeatReads` and `report.sh` prints it beside
# the session's own repeat count, never as the same figure: `dupReads` counts a repeat a *session* had, this counts one a
# *child* was handed. The three states a figure can be in are kept apart as everywhere else in the report: a count, a
# zero a record that was read gives, and the dash of a state written before the field existed.
case_report_theRuleRecordsTheSecondReadsItCounted() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/pi-trim-result.mjs tools/tooling.json
  local d p f out
  d=$(scratch); p=$(new_project)
  # One directory per item, because the rule's record is read from beside the item's own stream.
  mkdir -p "$d/i31" "$d/i32" "$d/i33"
  for i in 31 32 33; do
    cat > "$d/i$i/events.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/PLACEHOLDER/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"content":[]},"toolResults":[]}
JSONL
    sed -i "s|PLACEHOLDER|$i|" "$d/i$i/events.jsonl"
  done
  # #31 was handed two paths a second time — one served under `measure` and one withheld, which is why the record line
  # carries the arm — and #32's record is the repeat of an unchanged path alone, so it counted no second read. #33's
  # directory holds no record, which is the null the figure keeps apart from a zero.
  printf 'LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=4 arm=measure\nLOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=6 arm=refuse\nLOOP-TOOL-RESULT-REPEAT: ctx_read chars=90 kept=40\n' \
    > "$d/i31/tool-result-trims.log"
  printf 'LOOP-TOOL-RESULT-REPEAT: read chars=90 kept=40\n' > "$d/i32/tool-result-trims.log"
  init_state "$p" 3 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2},{"issue":33,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 42 --events "$d/i31/events.jsonl" >/dev/null
  run_state "$p" done 32 --result done --verdict closed --wall 42 --events "$d/i32/events.jsonl" >/dev/null
  run_state "$p" done 33 --result done --verdict closed --wall 42 --events "$d/i33/events.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "2" "$(jq -r '.items[] | select(.issue == 31) | .metrics.repeatReads' "$f")" \
    "the second reads the rule counted are recorded per item, read from the record beside its stream"
  assert_eq "0" "$(jq -r '.items[] | select(.issue == 32) | .metrics.repeatReads' "$f")" \
    "a record that was read and holds no second read says 0, which is a measurement"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 33) | .metrics.repeatReads' "$f")" \
    "and an item whose directory holds no record records nothing, never a zero"
  out=$(run_report "$p") || fail "the report failed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "2 second reads counted by the repeat-read rule" \
    "the trend prints the count the rule kept, beside the session's own repeat figure and not as one"
  # A state written before the figure existed holds the key not at all: the dash and its reason, never a zero.
  jq 'del(.items[].metrics.repeatReads)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the figure existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  reads:' || true)" \
    "the repeat-read count is unrecorded — this state predates the figure" \
    "a state that predates the count says so rather than naming a run that counted none"
  return 0
}

# The cost reader summed the turns and the sessions a rotated stream still holds, and nothing said the rest was
# dropped (issue #841): in the run started 2026-11-09T21:42:41Z nine of fifteen item streams carried a
# `stream_rotation` record — 1 697 dropped turns against the 1 372 the state recorded, 72 255 266 B in their
# `dropped_bytes` — so `metrics.turns`, `metrics.tokens`, `metrics.phases`, `metrics.roles` and `metrics.afterGate`
# were lower bounds printed as measurements, and the report printed them beside the two figures a reader would
# compare them with. So the record of the rotation joins the item's metrics and the trend names the items whose
# figures are short, with the figure each dropped. A **warning, never a stop**: nothing reads the field to end a
# child.
case_report_aTruncatedStreamSaysSo() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trunc_line
  d=$(scratch); p=$(new_project)
  # #21's stream is the shape a rotation leaves: the record as its first line, then the turns that survived it. The
  # figures are `items/833/events.jsonl`'s own — 277 turns dropped for 8 804 864 B. #22's stream was never rotated, so
  # the line must not name it, and its `metrics.streamRotation` is `null` rather than absent. #23's stream was rotated
  # by the delta pass alone — bytes dropped, no turn — so it is no lower bound and its bytes are still part of what
  # the bound removed. #24's stream carries **two** records, which the adapter does not write and a reader may still
  # meet (a stream appended to by a rotation that did not replace the first): the turn count is the greatest record's
  # and the bytes are the records' sum, so a reader that summed the count would say 32 turns and one that took the
  # greatest byte figure would lose the other record's 400 000.
  cat > "$d/rotated.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_lines":16662,"dropped_bytes":8804864,"dropped_turn_ends":277,"at":"2026-11-09T22:10:00Z"}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":100,"output":10,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  cat > "$d/whole.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":200,"output":20,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  cat > "$d/deltas.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_lines":900,"dropped_bytes":100000,"dropped_turn_ends":0,"at":"2026-11-09T22:20:00Z"}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/23/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":300,"output":30,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  cat > "$d/twice.jsonl" <<'JSONL'
{"type":"stream_rotation","dropped_lines":400,"dropped_bytes":400000,"dropped_turn_ends":12,"at":"2026-11-09T22:30:00Z"}
{"type":"stream_rotation","dropped_lines":120,"dropped_bytes":100000,"dropped_turn_ends":20,"at":"2026-11-09T22:40:00Z"}
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/24/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":400,"output":40,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  init_state "$p" 4 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/rotated.jsonl" >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/whole.jsonl" >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 42 --events "$d/deltas.jsonl" >/dev/null
  run_state "$p" done 24 --result done --verdict closed --wall 42 --events "$d/twice.jsonl" >/dev/null
  f=$(state_file "$p")
  # The record's two figures are in the item's metrics, as numbers: the case cannot pass on two nulls, which is the
  # shape a report that read the stream again at print time would leave it in.
  assert_eq "277" "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.droppedTurnEnds' "$f")" \
    "the turns a rotation dropped are recorded beside the spend they are missing from"
  assert_eq "8804864" "$(jq -r '.items[] | select(.issue == 21) | .metrics.streamRotation.droppedBytes' "$f")" \
    "and the bytes that rotation removed, as the stream's own record states them"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 22) | .metrics.streamRotation' "$f")" \
    "an item whose stream was never rotated records none, never a zero"
  assert_eq "0" "$(jq -r '.items[] | select(.issue == 23) | .metrics.streamRotation.droppedTurnEnds' "$f")" \
    "a rotation that removed only deltas records no turn, and still records its bytes"
  assert_eq "100000" "$(jq -r '.items[] | select(.issue == 23) | .metrics.streamRotation.droppedBytes' "$f")"
  assert_eq "20" "$(jq -r '.items[] | select(.issue == 24) | .metrics.streamRotation.droppedTurnEnds' "$f")" \
    "two records: the turn count is the greatest record's, a cumulative figure and never a sum"
  assert_eq "500000" "$(jq -r '.items[] | select(.issue == 24) | .metrics.streamRotation.droppedBytes' "$f")" \
    "while the bytes are the records' sum, each record stating its own rotation's removals"
  out=$(run_report "$p") || fail "the report failed"
  trunc_line=$(printf '%s\n' "$out" | grep '^  truncated:' || true)
  [ -n "$trunc_line" ] || fail "the trend printed no line saying a figure is a lower bound (issue #841)"
  assert_contains "$trunc_line" "2 of 4 items are a lower bound" \
    "the line counts the items whose figures are short against the items of the run"
  assert_contains "$trunc_line" "297 turns dropped and 9 MiB removed by the 3 rotated streams" \
    "prints the turns of the items that lost one and the bytes of every rotated stream: #23 is in the bytes and in no turn, and #24's two records are one record's turns and both records' bytes"
  assert_contains "$trunc_line" "#21 277 · #24 20" \
    "and names the items with the figure each dropped, the shape the calls and reads lines print"
  assert_not_contains "$trunc_line" "#22" "while an item whose stream was never rotated is not named"
  assert_not_contains "$trunc_line" "#23" "nor one whose rotation took no turn, its bytes still being counted"
  # A state written before the field existed holds spend and no rotation at all, and the dash it prints says so
  # rather than reading as a run whose streams were never rotated — the distinction the repeat-reads line makes.
  jq 'del(.items[].metrics.streamRotation)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the field existed"
  assert_contains "$(printf '%s\n' "$out" | grep '^  truncated:' || true)" \
    "- · this state records no stream rotation — it was written before the report counted one" \
    "a state that predates the field says so, instead of reading as a run of streams nobody rotated"
  # …and a state of this era whose one rotation took no turn: the bytes are printed, no item is called a lower
  # bound, and the line does not read as a run whose streams were never rotated.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --events "$d/deltas.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run whose one rotation took no turn"
  assert_contains "$(printf '%s\n' "$out" | grep '^  truncated:' || true)" \
    "no figure of this run is a lower bound — 0.1 MiB removed by the 1 rotated stream, no turn dropped · #51" \
    "a rotation that took no turn prints its bytes and says no figure is short"
  # …and a state of this era whose items met no rotation prints the other dash.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":51,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 51 --result done --verdict closed --events "$d/whole.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run whose streams were never rotated"
  assert_contains "$(printf '%s\n' "$out" | grep '^  truncated:' || true)" \
    "- · no item had its stream rotated" \
    "and a run whose streams all stayed inside their bound prints the reason, not a zero"
}

# The report totalled a run's spend and never said which phase spent it (issue #759): a run that paid two thirds
# of its clock inside the configured gate command and a run that paid it reading printed the same shapes, which is
# the defect `LOOP_ITEM_TOKENS_WARN` was added to cure one level down (#662) — the number was printed beside nothing
# it could be judged against. The three figures the trend now carries are read from what the item's own stream
# records: the children's `turn_end` durations (the model time), the `tool_execution_end` durations of the calls that
# ran the gate and of every other tool, the tokens of each session split by the role its prompt names, and the share
# of them spent from the turn that first ran a gate. The stream below is one item: a worker that reads, runs the
# gate and answers, a reviewer that reads once and a tail that answers — 7 500 ms of model time, 5 000 ms in the
# gate, 300 ms in the one read, 6 + 1 + 1 Mtok by role and 5 of the worker's 6 Mtok after its first gate.
case_report_theSpendIsSplitByPhaseRoleAndGate() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line roles_line gate_line
  d=$(scratch); p=$(new_project)
  cat > "$d/split.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","durationMs":300,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":3000000,"cacheWrite":0},"durationMs":2000,"content":[{"type":"toolCall","id":"c2","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":3000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s3"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-tail-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/split.jsonl" >/dev/null
  f=$(state_file "$p")
  # The split is recorded where the money is spent — in the item's own stream, at the moment its record is written —
  # so the report derives the three lines from the state and never from a stream it would have to find again.
  assert_eq "7500" "$(jq -r '.items[0].metrics.phases.modelMs' "$f")" \
    "the model time is the sum of the children's own turn durations"
  assert_eq "5000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "the gate time is the durations of the calls that ran the gate, not of every tool"
  assert_eq "300" "$(jq -r '.items[0].metrics.phases.otherMs' "$f")" "and every other tool is the third bucket"
  assert_eq "6000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" \
    "the tokens are split by the role each session's prompt names"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" "the reviewer's own session is told apart"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.tail' "$f")" \
    "and so is the tail's, which a role read from the word 'reviewer' alone would fold into the worker's"
  assert_eq "5000000" "$(jq -r '.items[0].metrics.afterGate.tokens' "$f")" \
    "the share after the first gate counts the turns from the gate on, in the sessions that ran one"
  assert_eq "6000000" "$(jq -r '.items[0].metrics.afterGate.total' "$f")" \
    "against those sessions' own tokens, not against every session of the item"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  [ -n "$phases_line" ] || fail "the trend printed no phases line"
  assert_contains "$phases_line" "model 7.5 s · gate 5 s · other 0.3 s · 12.8 s over 1 item" \
    "the trend splits the run's clock by the phase that spent it, and totals it"
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "worker 6 Mtok · reviewer 1 Mtok · tail 1 Mtok · 8 Mtok over 1 item" \
    "and its tokens by the role that spent them, with the figure each one is a share of"
  gate_line=$(printf '%s\n' "$trend" | grep '^  after the first gate:' || true)
  [ -n "$gate_line" ] || fail "the trend printed no after-the-gate line"
  assert_contains "$gate_line" "83 % — 5 of 6 Mtok, from the first gate of 1 session" \
    "and the share of the item's tokens spent after its first gate, with the two numbers it is a share of"
}

# One reviewer figure held two reviewers (issue #864): a session is keyed by the prompt file it was handed, and the
# role map matched the word `reviewer` alone, so `reviewer-pre-gate-prompt.md` — the round that reads the diff before
# the gate — was charged to `reviewer`. Measured on the run of 2026-11-11T20:36:10Z, item #859: `roles: {worker:
# 4132852, reviewer: 5576103, tail: 131490}`, so review read as 56.7 % of the run's 9 840 445 tokens, more than the
# worker that wrote the change, with two reviewers inside the one figure — and the split that says whether the
# pre-gate round earned its price was the one the record could not answer. `tools/loop-spend.py` already charges the
# two apart (its `byRole` read `reviewer-pre-gate` 12 sessions / 17 557 461 tokens beside `reviewer` 13 / 71 202 907
# over the same window), so the engine measured the distinction and the frozen state lost it. The stream below is one
# item: a worker, a reviewer and the round before the gate, 1 + 2 + 4 Mtok.
case_report_thePreGateRoundIsChargedToItsOwnRole() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/pre-gate.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s3"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/reviewer-pre-gate-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":4000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --events "$d/pre-gate.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "4000000" "$(jq -r '.items[0].metrics.roles["reviewer-pre-gate"]' "$f")" \
    "the round before the gate is a bucket of its own, not part of the reviewer's"
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" \
    "and the reviewer's figure holds only its own session's tokens"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "nor does it reach the worker's"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "worker 1 Mtok · reviewer 2 Mtok · reviewer-pre-gate 4 Mtok · 7 Mtok over 1 item" \
    "and the trend names the phase that spent the money beside the reviewer it used to be folded into"
}

# A command that names the gate's path is not a call that runs it (issue #830). The split above is taken at the first
# turn whose call runs the gate, and the engine read every word of a command as a possible program: `sed -n '1,60p'
# tools/loop/gate.sh` and `git show HEAD:tools/loop/gate.sh` run `sed` and `git` and only read the gate, and
# `gate.sh --plan` — the call the worker's own Phase D asks for first, before it runs anything — runs no step at all.
# Measured over the five items the item was filed from (`.pi/issue-loop/items/{719,738,808,810,819}/events.jsonl`,
# 2026-11-10): every session the record splits at was split at one of those three shapes, so the 67 % the report
# printed was the item's own derivation read as its tail. This case pins both arms: a mention and a plan are no
# gate, and an invocation behind the `cd … &&` and `timeout <n>` prefixes a child writes is still one.
case_report_aCallThatNamesTheGateIsNotAGateRun() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend gate_line
  d=$(scratch); p=$(new_project)
  cat > "$d/mention.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_shell","arguments":{"command":"sed -n '1,60p' tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_shell","durationMs":400,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c2","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh --plan --base abc1234"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_shell","durationMs":600,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":3000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  cat > "$d/invoked.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"g1","name":"ctx_shell","arguments":{"command":"cd /w && timeout 300 bash ./tools/loop/gate.sh --base abc1234"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"g1","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 42 --events "$d/mention.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.afterGate' "$f")" \
    "a session whose only gate.sh words read the file and ask for a plan ran no gate, so there is no turn to split at"
  assert_eq "3000" "$(jq -r '.items[0].metrics.phases.modelMs' "$f")" "the turns' own durations are still the model time"
  assert_eq "0" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "a read of the gate and a plan are no gate time, though both are the path the engine matches"
  assert_eq "1000" "$(jq -r '.items[0].metrics.phases.otherMs' "$f")" "and they are the other tools they are"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  gate_line=$(printf '%s\n' "$trend" | grep '^  after the first gate:' || true)
  [ -n "$gate_line" ] || fail "the trend printed no after-the-gate line"
  assert_contains "$gate_line" "- · no item of this run ran a gate in its stream" \
    "the run whose only gate.sh words were a read and a plan prints the dash, not a share over the whole item"
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 42 --events "$d/invoked.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "5000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "the call that starts the gate behind a cd and a timeout is the gate, so its duration is the gate time"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.afterGate.tokens' "$f")" \
    "and the split is still taken at the turn that ran it, from that turn on"
  out=$(run_report "$p") || fail "the report failed for the state that ran a gate"
  gate_line=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p" | grep '^  after the first gate:' || true)
  assert_contains "$gate_line" "75 % — 3 of 4 Mtok, from the first gate of 1 session" \
    "the share is over the session that ran the gate, with both numbers it is a share of"
}

# A check the gate would run is the gate's time, whoever started it (issue #857). The bucket counted only the call that
# ran the gate program, so a child that ran the loop's own suites by hand paid the gate's work as ordinary tool time:
# measured on item #849's streaming record (`.pi/issue-loop/items/849/events.jsonl`), one `./tools/loop/gate.sh` at
# 823 s and four check calls a child ran by hand for 674 s — `loop-selftest.sh --group run` twice (304 s and 310 s),
# one 21 s case and one 39 s mutation run — the four of them standing **before** the gate's own call, so a bucket
# that took only the gate's call held its 823 s and left those 674 s as ordinary tool time. The map the profile
# declares (`LOOP_GATE_SUITES`, `LOOP_GATE_FIRST_STEPS`, `LOOP_GATE_COMPILED_CMD`) already names those checks. This
# case pins both halves: a check the map names is the gate's bucket wherever it stands in the item, and the part of
# that bucket no whole run paid is the figure the record now names, counted and priced (issue #937: a programme run
# whole — no `--case`, no `--tests` — is the gate's work, so the record counts the narrowed calls alone).
case_report_aCheckTheGateWouldRunIsTheGateTime() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/loop/tests/ tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line
  d=$(scratch); p=$(new_project)
  # The shape item #849's stream has: a case the worker iterates on, the gate, the loop's whole suite run by hand —
  # chained behind a `date -u`, as the recipes in the prompts write it — a call that is no check, and the gate's own
  # plan: 394 s of the item's clock in gate work, of which the 2 s no whole run paid is the figure the record names
  # (issue #937: a suite run whole is the gate's work under another name, so it is the bucket's and not the child's).
  cat > "$d/repeat.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/21/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_shell","arguments":{"command":"bash tools/loop/tests/loop-selftest.sh --case report#aCheckTheGateWouldRunIsTheGateTime"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_shell","durationMs":2000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c2","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c2","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c3","name":"ctx_shell","arguments":{"command":"date -u +%Y-%m-%dT%H:%M:%SZ && bash tools/loop/tests/loop-mutations-selftest.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c3","toolName":"ctx_shell","durationMs":387000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c4","name":"ctx_shell","arguments":{"command":"git status --porcelain"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c4","toolName":"ctx_shell","durationMs":300,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c5","name":"ctx_shell","arguments":{"command":"./tools/loop/gate.sh --plan --base abc1234"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c5","toolName":"ctx_shell","durationMs":600,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result done --verdict closed --wall 400 --events "$d/repeat.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "394000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" \
    "the case the child iterated on, the gate, and the suite it chained behind a 'date' are the gate bucket, whoever started them"
  assert_eq "900" "$(jq -r '.items[0].metrics.phases.otherMs' "$f")" \
    "and the call that is no check, and the plan, are the other tools they are"
  assert_eq '{"calls":1,"ms":2000}' "$(jq -c '.items[0].metrics.gateRepeat' "$f")" \
    "the one case the child narrowed to is the part of the gate no whole run paid, and the suite it ran whole is the bucket's, not the child's (issue #937)"
  assert_eq "5000000" "$(jq -r '.items[0].metrics.afterGate.tokens' "$f")" \
    "the split after the first gate is still taken at the gate: 5 of the item's 6 Mtok stand from the gate on, not from the suite the child ran before it"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  [ -n "$phases_line" ] || fail "the trend printed no phases line"
  assert_contains "$phases_line" "gate 394 s · other 0.9 s" \
    "the trend's gate bucket holds what the checks the gate would run cost the item, wherever a child ran them"
  assert_contains "$phases_line" "2 s of that gate was 1 check a child ran itself" \
    "and it names the narrowed checks of the bucket, not the whole suite the child ran by hand (issue #937)"
  # An item whose child ran the gate and no check by hand records nothing there: the field is `null`, never the zero a
  # run of none would read as, and the line carries no clause about a check the child did not run.
  cat > "$d/once.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/22/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"g1","name":"ctx_shell","arguments":{"command":"cd /w && timeout 300 bash ./tools/loop/gate.sh"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"g1","toolName":"ctx_shell","durationMs":5000,"isError":false}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":22,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 40 --events "$d/once.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "5000" "$(jq -r '.items[0].metrics.phases.gateMs' "$f")" "the gate's own run is still the gate time"
  assert_eq "null" "$(jq -r '.items[0].metrics.gateRepeat' "$f")" \
    "an item whose child ran no check by hand records none, not a count of zero"
  out=$(run_report "$p") || fail "the report failed for the state that repeated nothing"
  phases_line=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p" | grep '^  phases:' || true)
  assert_not_contains "$phases_line" "a child ran itself" \
    "and the phases line adds no clause about a check the item did not run"
}

# A figure nobody measured prints `-` with its reason, never a zero that reads as a measurement — the rule the
# spend columns keep (`report#zeroUsagePrintsDashNotZero`), applied to the three figures above: a stream that
# records no duration and no usage measures none of them, and a state written before the split existed says so
# rather than naming a run whose phases all cost nothing.
case_report_aStreamWithoutDurationsPrintsDash() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line roles_line gate_line
  d=$(scratch); p=$(new_project)
  # A stream of the shape a provider or a harness that reports nothing leaves: turns and calls, no duration, no
  # usage, no gate.
  cat > "$d/bare.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/31/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
{"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","isError":false}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 42 --events "$d/bare.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.phases' "$f")" "a stream that reports no duration records no phase figure"
  assert_eq "null" "$(jq -r '.items[0].metrics.roles' "$f")" "and no role figure either"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  assert_contains "$phases_line" "- · no item recorded a phase duration" \
    "the trend prints a dash and its reason, not three zeros"
  assert_not_contains "$phases_line" "0 s" "a phase nobody measured is not printed as a zero"
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "- · no item recorded a session role" "and the same for the role split"
  gate_line=$(printf '%s\n' "$trend" | grep '^  after the first gate:' || true)
  assert_contains "$gate_line" "- · no item of this run ran a gate in its stream" \
    "and for the share a gate nobody ran has no position to split at"
  assert_not_contains "$gate_line" "%" "no percentage is invented over a zero"
  # A state written before the split was recorded holds the tokens and no phase figure, and says so rather than
  # naming a run whose phases each cost nothing — the distinction the calls line already makes.
  run_state "$p" stop "the case ended the run between its states" >/dev/null
  init_state "$p" 1 90
  printf '[{"issue":41,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  cat > "$d/used.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/41/worker-prompt.md"}]}}
{"type":"message_update","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  run_state "$p" done 41 --result done --verdict closed --events "$d/used.jsonl" >/dev/null
  f=$(state_file "$p")
  jq 'del(.stateDigest) | (.items[] | .metrics.phases) = null | (.items[] | .metrics.roles) = null
      | (.items[] | .metrics.afterGate) = null' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the split existed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "phases: - · this state records no phase durations — it was written before the report read them" \
    "a state that predates the split says so, instead of naming a run whose phases cost nothing"
  assert_contains "$trend" "after the first gate: - · this state records no gate share — it was written before the report read one" \
    "and the same for the share after the gate"
}

# A role's tally said how many tokens it spent and never which model answered (issue #823). The answering model is
# already on the wire — every assistant message in the stream carries `model`, and `responseModel` when the provider
# reports a concrete one — so the `turn_end` that carries the usage carries the model too, and the state's per-role
# tally names it beside the role's total. The reviewer's configured model is the case the item names: a run that
# prices a role apart can only be read back from the item's own record, and `metrics.roles.reviewer` still holds the
# reviewer's total unchanged.
case_report_aRolesTokensRecordTheModelThatAnswered() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/models.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"minimax-m3.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":61,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 61 --result done --verdict closed --wall 42 --events "$d/models.jsonl" >/dev/null
  f=$(state_file "$p")
  # The model lives beside the role's own total, in the state: which model a role's tokens were charged to is a fact
  # of the item's own record, never of the configuration a reader opens afterwards.
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roleModels.reviewer["minimax-m3.1-flash"]' "$f")" \
    "the reviewer's tokens are recorded under the model that answered them"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roleModels.worker["mimo-v2.6-flash"]' "$f")" \
    "and the worker's under its own"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" \
    "the role's own total is unchanged beside the model it was split by"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "worker (mimo-v2.6-flash) 1 Mtok · reviewer (minimax-m3.1-flash) 1 Mtok · 2 Mtok over 1 item" \
    "and the trend reads role (model) tokens, with the totals it is over"
}

# A model switch mid-session is a fact and not a rounding error (issue #823): a role that answered on two models is
# two tallies, each charged the tokens it produced, rather than one row priced at whichever model came first.
case_report_aSessionThatSwitchedModelRecordsBothTallies() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/switch.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/71/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"turn_end","message":{"role":"assistant","model":"minimax-m3.1-flash","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":71,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 71 --result done --verdict closed --wall 42 --events "$d/switch.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roleModels.worker["mimo-v2.6-flash"]' "$f")" \
    "the first model keeps the tokens of the turns it answered"
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roleModels.worker["minimax-m3.1-flash"]' "$f")" \
    "and the second its own, rather than one row merging the switch away"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "and the role's total is the sum of both"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "worker (mimo-v2.6-flash) 1 Mtok · worker (minimax-m3.1-flash) 2 Mtok" \
    "the trend prints two rows for the one role, because the switch is a fact"
}

# A state that records no model is not a state that recorded one and lost it (issue #823): a stream whose turns name
# none — an older harness, a fixture — and a state written before the field existed both keep the role totals and name
# no model, rather than printing a row with an empty parenthetical or a zero nobody measured.
case_report_aStateWithoutAModelKeepsItsRoleTotals() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/nomodel.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/81/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":81,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 81 --result done --verdict closed --wall 42 --events "$d/nomodel.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.roleModels' "$f")" \
    "a stream that names no model records none, never an empty tally"
  assert_eq "1000000" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "and the role's own total is untouched"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "worker 1 Mtok over 1 item" "the trend keeps the role total it always printed"
  assert_not_contains "$roles_line" "(" "and invents no model to name"
  # …and a state written before the field existed — the shape `del` gives a state of this era — reads the same way, so
  # an archived run reported after the change still prints its role totals and names no model.
  jq 'del(.stateDigest) | del(.items[].metrics.roleModels)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the model was recorded"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$(printf '%s\n' "$trend" | grep '^  roles:' || true)" "worker 1 Mtok over 1 item" \
    "a state that predates the field keeps its role totals"
}

# A role left on a model the stream did not name — the default command, an older harness — needs no label, but its
# tokens are still its tokens (issue #823): the rows the line prints add up to the total it is over, so the part of a
# role's spend no model explained prints as the role alone rather than vanishing from a line that still counts it.
case_report_aRoleWhoseTurnNamedNoModelKeepsItsRow() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/mixed.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/91/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
{"type":"session","version":3,"id":"s2"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/91/reviewer-prompt-1.md"}]}}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":3000000,"cacheWrite":0},"durationMs":500,"content":[]},"toolResults":[]}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":91,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 91 --result done --verdict closed --wall 42 --events "$d/mixed.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "null" "$(jq -r '.items[0].metrics.roleModels.reviewer' "$f")" \
    "the reviewer's turns named no model, so the role records none"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.roles.reviewer' "$f")" "and its tokens are still its tokens"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  assert_contains "$roles_line" "worker (mimo-v2.6-flash) 1 Mtok · reviewer 3 Mtok · 4 Mtok over 1 item" \
    "the modelled tally names its model, the unmodelled one keeps the role's row, and the rows are the total"
}

# A turn the record cannot place under a role was in the item's tokens and in none of the buckets (issue #832): the
# role split is folded from the sessions, and a `session` record opens a child's stream only where the stream still
# carries it — a rotation takes the head, and a harness can write the record late. Measured on the run of
# 2026-11-07T19:53:44Z (`.pi/issue-loop/runs/2026-11-07T19:53:44Z.json`; the totals read with `jq` and kept in
# `evidence/measure-run-totals.log`): its 13 items recorded 73 220 472 tokens against 55 676 163 under a role —
# 17 544 309, 24 %, that the trend printed inside no bucket and never named. So the
# turns no session record reaches are a bucket of their own, and the buckets the line prints are the total it is over.
case_report_aTurnNoSessionRecordReachesIsItsOwnBucket() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend roles_line
  d=$(scratch); p=$(new_project)
  cat > "$d/orphan.jsonl" <<'JSONL'
 {"type":"turn_end","message":{"role":"assistant","model":"mimo-v2.6-flash","usage":{"input":0,"output":0,"cacheRead":2000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/101/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","model":"minimax-m3.1-flash","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[]},"toolResults":[]}
 {"type":"message_update","usage":{"input":91420,"output":145964,"cacheRead":0,"cacheWrite":0}}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":101,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 101 --result done --verdict closed --wall 42 --events "$d/orphan.jsonl" >/dev/null
  f=$(state_file "$p")
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roles.unattributed' "$f")" \
    "the turns no session record reaches are a bucket of their own"
  assert_eq "1237384" "$(jq -r '.items[0].metrics.roles.worker' "$f")" "beside the role the session names"
  assert_eq "2000000" "$(jq -r '.items[0].metrics.roleModels.unattributed["mimo-v2.6-flash"]' "$f")" \
    "and the model those turns named is keyed as the bucket, never under the worker the roles reading used to give them"
  assert_eq "3000000" "$(jq -r '.items[0].metrics.tokens.cacheRead' "$f")" \
    "and the two buckets are the tokens the item already counted"
  # …and a turn the stream ends **inside** — the last `message_update` of a child the run ended at a bound, whose
  # `turn_end` never arrives — is a turn too (issue #832): the reader that fills the buckets counts it, so the
  # buckets still add up to the total. Measured on item 819 of the run this change cites: 200 800 tokens of that
  # item's 6 489 672 stood in no bucket that way before this line existed.
  assert_eq "237384" "$(jq -r '.items[0].metrics.tokens.input + .items[0].metrics.tokens.output' "$f")" \
    "the partial turn's usage is counted in the item's total"
  assert_eq "$(jq -r '[.items[0].metrics.tokens | .input + .output + .cacheRead + .cacheWrite] | add' "$f")" \
    "$(jq -r '[.items[0].metrics.roles | to_entries[] | .value] | add' "$f")" \
    "so the buckets the split holds are exactly the tokens the item's total holds"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  roles_line=$(printf '%s\n' "$trend" | grep '^  roles:' || true)
  [ -n "$roles_line" ] || fail "the trend printed no roles line"
  assert_contains "$roles_line" "3.2 Mtok over 1 item" \
    "the trend prints every bucket the record holds, and the rows the line prints are the total it is over"
}

# The phase line printed three buckets and a total that covered a third of the run it was read against, and nothing
# said so (issue #832): measured on the run of 2026-11-07T19:53:44Z, the three phase counters held 7 586 s of a
# 24 104 s window — nothing in the block said the figures are measures of different things, or where the difference
# goes. The state records both halves — `metrics.phases` and the item's own `wallSeconds` — so the line prints the
# clock the three buckets are a share of, and names what lies outside both a turn and a tool.
case_report_thePhaseLineNamesTheClockItIsAShareOf() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend phases_line
  d=$(scratch); p=$(new_project)
  cat > "$d/phased.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/102/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"ctx_read","arguments":{"path":"a"}}]},"toolResults":[]}
 {"type":"tool_execution_end","toolCallId":"c1","toolName":"ctx_read","durationMs":300,"isError":false}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":102,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 102 --result done --verdict closed --wall 42 --events "$d/phased.jsonl" >/dev/null
  f=$(state_file "$p")
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  phases_line=$(printf '%s\n' "$trend" | grep '^  phases:' || true)
  [ -n "$phases_line" ] || fail "the trend printed no phases line"
  assert_contains "$phases_line" "model 1 s · other 0.3 s · 1.3 s over 1 item, 3 % of the 42 s of item wall — 40.7 s of it in neither a turn nor a tool" \
    "the phase line names the item clock the three buckets are a share of, and what they leave out"
  # …and an item whose record holds no wall has no denominator: the line says so rather than printing the total as if
  # it were the clock it was read against.
  jq 'del(.stateDigest) | del(.items[].metrics.wallSeconds)' "$f" > "$f.old" && mv "$f.old" "$f"
  out=$(run_report "$p") || fail "the report failed for an item that recorded no wall"
  phases_line=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p" | grep '^  phases:' || true)
  assert_contains "$phases_line" "1.3 s over 1 item — no item wall recorded to read it against" \
    "an item that recorded no wall leaves the line with no denominator, and says so"
}

# The two figures the trend block did not state (issue #883): how much of the item clock the **gate** was, and how
# much of the run's window no item's wall covers. Both were read by hand out of `items/*/` — the phase line says
# where the spend went and never what share of the wall the gate is, and the window is the one clock that neither
# the walls nor the holds are a share of. Measured on the run of 2026-11-13T05:47:11Z: the gate 4 568 s of #853's
# 5 709 s wall (80 %), 60.4 % for #865, 58.8 % for #864, and 45 173 s of window against 22 925 s of walls — 22 247 s
# (49.3 %) outside items. Every input is a recorded number (`.items[].metrics.phases.gateMs`, `.metrics.wallSeconds`,
# `.run.startedEpoch` and `.run.stop.at`), so the two rows are readings and never a second clock.
case_report_theTrendBlockNamesTheGateShareAndTheOutsideWindow() {
  # files: tools/loop/gate.sh tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local d p f out trend gate_line outside_line start stop
  d=$(scratch); p=$(new_project)
  # Two items, each a turn and one gate call: 1 s of model time and 8 s of gate over a 12.5 s wall, and 2 s and
  # 6.7 s over the same wall. The share the line totals is then 58.8 % — a figure that only the tenths places can
  # tell apart from #864's 58.8 % — and the two per-item shares are 64 % and 53.6 %.
  cat > "$d/gate101.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s1"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/101/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":1000,"content":[{"type":"toolCall","id":"c1","name":"bash","arguments":{"command":"./tools/loop/gate.sh --group quick"}}]},"toolResults":[]}
 {"type":"tool_execution_end","toolCallId":"c1","toolName":"bash","durationMs":8000,"isError":false}
JSONL
  cat > "$d/gate102.jsonl" <<'JSONL'
 {"type":"session","version":3,"id":"s2"}
 {"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/102/worker-prompt.md"}]}}
 {"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":0,"cacheRead":1000000,"cacheWrite":0},"durationMs":2000,"content":[{"type":"toolCall","id":"c2","name":"bash","arguments":{"command":"./tools/loop/gate.sh --group quick"}}]},"toolResults":[]}
 {"type":"tool_execution_end","toolCallId":"c2","toolName":"bash","durationMs":6700,"isError":false}
JSONL
  init_state "$p" 2 90
  printf '[{"issue":101,"class":"bug","verdict":"eligible","rank":1},{"issue":102,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 101 --result done --verdict closed --wall 12.5 --events "$d/gate101.jsonl" >/dev/null
  run_state "$p" done 102 --result done --verdict closed --wall 12.5 --events "$d/gate102.jsonl" >/dev/null
  # The window is the start and the stop the state records: a run of 300 s between them, dated here rather than
  # slept, so the figure the report prints is arithmetic over two recorded instants.
  f=$(state_file "$p")
  start=1700000000; stop=$((start + 300))
  jq --argjson s "$start" --arg at "$(date -u -d "@$stop" '+%Y-%m-%dT%H:%M:%SZ')" \
    '.run.startedEpoch = $s | .run.stop = {reason: "deadline", at: $at} | del(.stateDigest)' "$f" > "$f.w" && mv "$f.w" "$f"
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  gate_line=$(printf '%s\n' "$trend" | grep '^  gate share:' || true)
  [ -n "$gate_line" ] || fail "the trend printed no gate-share line: $trend"
  assert_contains "$gate_line" \
    "58.8 % — 14.7 s of the 25 s of item wall over 2 items · worst #101 64 % · #102 53.6 %" \
    "the gate share names the gate bucket as a share of the item wall, and the worst two items behind the total"
  outside_line=$(printf '%s\n' "$trend" | grep '^  outside items:' || true)
  [ -n "$outside_line" ] || fail "the trend printed no outside-items line: $trend"
  assert_contains "$outside_line" \
    "91.7 % — 275 s of the 300 s window outside every item wall (25 s over 2 items)" \
    "the window the run recorded, minus the walls its items recorded, as the time no item covers"
  assert_not_contains "$outside_line" "recorded wait" "a run that waited in no hold names no wait"
  # A run whose items spent nothing in a gate is a share of zero that nobody measured: the row says which, rather
  # than printing `0 %` as if a gate had run for no time, and a run whose record carries no stop has no window.
  jq '(.items[].metrics.phases.gateMs) = 0 | del(.run.stop) | del(.stateDigest)' "$f" > "$f.n" && mv "$f.n" "$f"
  out=$(run_report "$p") || fail "the report failed for a run whose gate cost nothing"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "gate share: - · no item of this run spent time in a gate" \
    "a gate nobody spent time in prints a dash with its reason, not a share of zero"
  assert_contains "$trend" "outside items: - · this state records no run window" \
    "a record with no stop has no window, and says so rather than dating itself from the moment the report ran"
  # A state written before the phase buckets existed holds no gate time to read: the row is the dash the whole
  # block prints for the same state, because a reader must be able to tell `not recorded` from `no gate ran`.
  jq --argjson s "$start" --arg at "$(date -u -d "@$stop" '+%Y-%m-%dT%H:%M:%SZ')" \
    '.run.startedEpoch = $s | .run.stop = {reason: "deadline", at: $at} | del(.items[].metrics.phases) | del(.stateDigest)' "$f" > "$f.o" &&
    mv "$f.o" "$f"
  out=$(run_report "$p") || fail "the report failed for a state written before the phases existed"
  assert_contains "$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")" \
    "gate share: - · this state records no phase durations — it was written before the report read them" \
    "a state whose items record no phases says the figure was never recorded, not that no gate ran"
}

# Whether the loop is getting more often right is not a question one run's rows answer: a run that cost what the
# last one cost prints the same shapes as one that is improving, so the figures the state records per item are
# totalled here (issue #247). The pass rate is counted from the round's **verdict**, not from `reviewRounds`:
# `run.sh:1680` sets the count before the reviewer runs, so an item whose round 1 refused and then blocked records
# `1` exactly as one whose round 1 passed — measured on the tree's own state, #16 and #197 are blocked that way
# against `VERDICT: FAIL` reports, and #51 carries the same count for a round 1 that was cut at the turn bound, with
# no `VERDICT:` line at all (review rounds 1 and 2, blocking). The state therefore records the verdict
# (`done --review-verdict`), and the buckets are told apart: a round 1 that passed, a round 1 that refused and whose
# round 2 passed, a round that ended without a verdict, and an item no round ran for.
case_report_trendFiguresFromState() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out trend
  p=$(new_project)
  init_state "$p" 8 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4},{"issue":25,"class":"bug","verdict":"eligible","rank":5},{"issue":26,"class":"bug","verdict":"eligible","rank":6},{"issue":27,"class":"bug","verdict":"eligible","rank":7},{"issue":28,"class":"bug","verdict":"eligible","rank":8}]' |
    run_state "$p" queue >/dev/null
  # Two round-1 passes, one item that passed on round 2, two round 1s that were REFUSED (one of them the last
  # round it got), one round that ended without a verdict, one item with review off and one never reviewed.
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 --review-verdict PASS >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 200 --rounds 1 --review-verdict NOTES >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 403 --rounds 2 --review-verdict PASS >/dev/null
  run_state "$p" done 24 --result blocked --verdict blocked --wall 900 --rounds 1 --review-verdict FAIL >/dev/null
  run_state "$p" done 25 --result blocked --verdict blocked --wall 1644 --rounds 1 --review-verdict round2-ended >/dev/null
  run_state "$p" done 26 --result blocked --verdict blocked --rounds 1 --review-verdict cut-short >/dev/null
  run_state "$p" done 27 --result done --verdict closed --rounds 0 --review-verdict off >/dev/null
  run_state "$p" done 28 --result blocked --verdict blocked --rounds 0 >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: 2/5 first rounds passed · 1 undecided · 2 never reviewed" \
    "the rate counts the verdicts a round ended on: two passes of five decided rounds, one round without a verdict, two items no round ran for"
  assert_not_contains "$trend" "5/5" \
    "a round 1 that refused and then blocked, and a round that was cut, are not passes — the count-based numerator prints 5/5"
  assert_contains "$trend" "wall:   median 403 s (min 41, max 1644) · 5 items" \
    "the wall figures are the recorded walls, with the count printed beside them"
  assert_not_contains "$trend" "0/0" "the rate is never printed as a zero over a zero"
  # A state with an even number of walls takes the mean of the two middle values: 150.5 s prints as 151 s, because
  # the state records fractional seconds and a report that repeated them would imply a precision the loop has not.
  init_state "$p" 2 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 100.25 --rounds 1 --review-verdict PASS >/dev/null
  run_state "$p" done 32 --result done --verdict closed --wall 200.75 --rounds 1 --review-verdict PASS >/dev/null
  out=$(run_report "$p") || fail "the report failed for the even count"
  assert_contains "$out" "wall:   median 151 s (min 100, max 201) · 2 items" \
    "an even count takes the mean of the two middle walls, rounded to whole seconds"
}

# A round whose input the run's own cap cut decided on part of what it should have read, and until #936 the rate
# printed it the same as a round that read all of it: `LOOP_REVIEW_INPUT_MAX_BYTES` cut 59 % of #899's and 53 % of
# #878's input in the run of 2026-11-15T19:32:41Z, the figures reached the item's record (#924,
# `metrics.reviewInput`) and the report's per-item line, and the run's best-looking figure — `5/5 first rounds
# passed` — covered rounds handed the head of their part. The count belongs beside the rate because the two are one
# claim: six of that run's eleven items had a round cut, so `5/5` was a rate over five items of eleven and the line
# could not say so.
case_report_aCutRoundIsCountedBesideTheRate() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out trend
  p=$(new_project)
  init_state "$p" 3 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3}]' |
    run_state "$p" queue >/dev/null
  # Three round-1 passes, two of them on a round whose input the cap cut — the scale the tooling writes, quoted on
  # two items. The third read every byte and is not counted.
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 --review-verdict PASS \
    --review-input '1 of 1 parts over the 32000 B cap · 46649 of 78560 B cut (59 %) · review-1.cut.md' >/dev/null
  run_state "$p" done 22 --result done --verdict closed --wall 52 --rounds 1 --review-verdict PASS >/dev/null
  run_state "$p" done 23 --result done --verdict closed --wall 63 --rounds 1 --review-verdict PASS \
    --review-input '1 of 2 parts over the 32000 B cap · 46276 of 87437 B cut (53 %) · review-1.cut.md' >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: 3/3 first rounds passed (2 truncated)" \
    "the rate names how many of the run's rounds were handed a part the cap cut, printed beside the verdicts the rate counts"
  assert_contains "$trend" "(2 truncated) · 0 undecided · 0 never reviewed" \
    "and the buckets beside it are the ones the line printed before"
  # A run whose parts were all under the cap prints the line it always printed: the count is the record's, and a
  # round the bound never touched records none.
  init_state "$p" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result done --verdict closed --wall 41 --rounds 1 --review-verdict PASS >/dev/null
  out=$(run_report "$p") || fail "the report failed for a run no cap cut"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: 1/1 first rounds passed · 0 undecided · 0 never reviewed" \
    "a run no cap cut prints its rate with no truncation count beside it"
  assert_not_contains "$trend" "first rounds passed (" \
    "and names no cut at all, because a zero there would be a measurement nobody made"
}

# A figure nobody measured prints `-` with its reason, never a zero that reads as a measurement — the rule the
# spend columns keep (`report#zeroUsagePrintsDashNotZero`), applied twice: a run whose item was blocked before a
# review round ran and recorded no wall time, and a state written before the state recorded the round's verdict,
# whose round count alone cannot tell a pass from a refusal.
case_report_noRoundOrWallPrintsDashNotZero() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out trend
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 21 --result blocked --verdict blocked >/dev/null
  # #22 is a state written before the verdict was recorded: a round ran, and nothing says how it ended.
  run_state "$p" done 22 --result blocked --verdict blocked --rounds 1 >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: - · this state records no review verdict" \
    "a state whose items carry no verdict prints a dash and the reason, not a rate over a count that cannot tell a pass from a refusal"
  assert_contains "$trend" "wall:   - · no item recorded a wall time" "no wall and no median: the same"
  assert_not_contains "$trend" "median 0" "a median nobody measured is not printed as a zero"
  assert_not_contains "$trend" "0/0" "nor is a rate"
  # The same figures once the verdicts are recorded — a fresh state, because a second account of one item joins
  # its note and never rewrites its metrics (#284): no round ended in a verdict, and the buckets the report does
  # hold are named rather than folded into a zero.
  init_state "$p" 2 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1},{"issue":32,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  run_state "$p" done 31 --result blocked --verdict blocked --review-verdict off >/dev/null
  run_state "$p" done 32 --result blocked --verdict blocked --rounds 1 --review-verdict deadline >/dev/null
  out=$(run_report "$p") || fail "the report failed with a verdict recorded"
  trend=$(printf '%s\n' "$out" | sed -n "/^trend /,/^  landings:/p")
  assert_contains "$trend" "review: - · no round of this run ended in a verdict · 1 undecided · 1 never reviewed" \
    "a round the run's clock ended is undecided, named apart from the item no round ran for"
  assert_not_contains "$trend" "0/0" "and still no zero over a zero"
}

# The third figure the item asks for — the landings that reddened `main` — is the number the state now holds:
# each landing records the commit its merge made and the score of the push run that commit caused, read once by the
# state's writer (issue #709, which is the item `run-report-trend-figures` deferred it to). The report still reads
# the state and never the tracker — a `gh` on PATH that logs and fails is never called, which is the rule issue
# #247 set and this line keeps.
case_report_landingsAreTheStoredNumber() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/loop/tests/fixtures/scenarios/ tools/pi-child-events.sh tools/tooling.json
  local p d sf out landings red green absent
  p=$(new_project); d=$(scratch)
  red="a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  green="b1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
  absent="c1c2c3d4e5f60718293a4b5c6d7e8f9012345678"
  init_state "$p" 4 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","verdict":"eligible","rank":4}]' |
    run_state "$p" queue >/dev/null
  sf=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --wall 41 --rounds 1 \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$red" >/dev/null ||
    fail "the first landing was refused"
  run_state "$p" done 22 --result done --verdict closed --wall 42 --rounds 1 \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$green" >/dev/null ||
    fail "the second landing was refused"
  run_state "$p" done 23 --result done --verdict closed --wall 43 --rounds 1 \
    --merged-branch fix/issue-23-c --merged-commits 3333333 --merged-sha "$absent" >/dev/null ||
    fail "the third landing was refused"
  # #24 is a landing a state written before the commit was kept records: a branch, its commits and no commit.
  run_state "$p" done 24 --result done --verdict closed --wall 44 --rounds 1 \
    --merged-branch fix/issue-24-d --merged-commits 4444444 >/dev/null || fail "the fourth landing was refused"
  ( cd "$p" && GH_STUB_DIR="$(scenario landed)" bash "$LOOP_ENGINE/state.sh" score-landings >/dev/null 2>&1 ) ||
    fail "the score failed"
  assert_eq "true" "$(jq -r '.items[] | select(.issue == 21) | .landedReddenedMain' "$sf")" "the first landing is scored red"
  assert_eq "null" "$(jq -r '.items[] | select(.issue == 23) | .landedReddenedMain' "$sf")" \
    "the third has no run to read, so it stays unscored"
  # Every `gh` invocation from here on lands in the record file, so a report that read the tracker leaves a trace.
  mkdir -p "$d/bin"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s"\nexit 1\n' "$d/gh-calls.log" > "$d/bin/gh"
  chmod +x "$d/bin/gh"
  export PATH="$d/bin:$PATH"
  out=$(run_report "$p") || fail "the report failed with a gh on PATH"
  landings=$(printf '%s\n' "$out" | sed -n '/^  landings:/p')
  [ -n "$landings" ] || fail "the report printed no landings line"
  assert_contains "$landings" "1 of 2 reddened main" \
    "the number is the score the state stores: one of the two landings a run has read reddened the base"
  assert_contains "$landings" "1 unscored" "a landing whose run nobody has read is named apart, not counted green"
  assert_contains "$landings" "1 records no commit" "and so is a landing recorded before the commit was kept"
  assert_not_contains "$landings" "gh issue list" "the line points at no tracker read"
  assert_not_contains "$landings" "#21" "it invents no id it never read"
  [ ! -e "$d/gh-calls.log" ] || fail "the report called the tracker: $(cat "$d/gh-calls.log")"
}

# The run's verdict read per epic as well as per item (issue #920): the line groups the run's own items by the parent
# the screen recorded and gives the three figures a person asks an epic for — how many of its children closed, what
# they spent and what they cost in clock. `n` is the run's children of that epic and not the epic's own count, because
# the report reads the state and git and never the tracker, and a figure no child reported prints `-` with its reason
# rather than the zero a sum of nothing would read as (the rule every unreported figure in this report keeps).
case_report_theRunGroupsItsItemsByEpic() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p p2 d f out line bare
  p=$(new_project); p2=$(new_project); d=$(scratch)
  # Two children that each spent 2.5 Mtok: the epic's figure is their sum, which is the number a reader had to take
  # by hand out of six rows before this line existed.
  cat > "$d/spend.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"turn_end","message":{"role":"assistant","usage":{"input":2500000,"output":0,"cacheRead":0,"cacheWrite":0},"durationMs":1000,"content":[]}}
JSONL
  init_state "$p" 4 90
  printf '[{"issue":21,"class":"bug","parent":906,"verdict":"eligible","rank":1},{"issue":22,"class":"bug","parent":906,"verdict":"eligible","rank":2},{"issue":23,"class":"bug","verdict":"eligible","rank":3},{"issue":24,"class":"bug","parent":907,"verdict":"eligible","rank":4}]' |
    run_state "$p" queue >/dev/null || fail "the queue was refused"
  f=$(state_file "$p")
  run_state "$p" done 21 --result done --verdict closed --wall 1500 --events "$d/spend.jsonl" >/dev/null ||
    fail "the first child was not recorded"
  run_state "$p" done 22 --result blocked --verdict blocked --wall 31 --stop-reason refused --events "$d/spend.jsonl" >/dev/null ||
    fail "the second child was not recorded"
  run_state "$p" done 23 --result skipped --verdict skipped --wall 20 >/dev/null ||
    fail "the item in no epic was not recorded"
  run_state "$p" done 24 --result skipped --verdict skipped >/dev/null ||
    fail "the other epic's child was not recorded"
  assert_eq "906" "$(jq -r '.items[] | select(.issue == 21) | .parent' "$f")" "the record carries the epic"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | sed -n '/^by epic:/p')
  [ -n "$line" ] || fail "the report printed no epic line"
  assert_contains "$line" "epic #906: 1 of 2 children closed" \
    "the epic's children the run worked are counted with how many it closed"
  assert_contains "$line" "5 Mtok" "their spend is summed, in the unit every other token figure is printed in"
  assert_contains "$line" "25 m 31 s" "and their wall, in the clock the run's own bounds are read in"
  assert_contains "$line" "epic #907: 0 of 1 child closed · - tokens (no child reported them) · - wall (no child recorded one)" \
    "a figure no child reported is a dash with its reason, never a zero, and an epic of one child is not 'children'"
  assert_contains "$line" "1 item(s) in no epic" "an item outside every epic is named, so the groups and the table agree"
  case "$line" in
    *"epic #906"*"epic #907"*) ;;
    *) fail "the epics are printed in one order, the one the record's own ids give: $line" ;;
  esac
  assert_not_contains "$line" "#23" "an item in no epic is counted, not grouped"
  # A run whose items belong to no epic says so rather than printing an empty line: the state a run of top-level
  # items writes carries `parent: null` on every record, which is not an epic of its own.
  init_state "$p2" 1 90
  printf '[{"issue":31,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p2" queue >/dev/null ||
    fail "the second project's queue was refused"
  run_state "$p2" done 31 --result done --verdict closed --wall 42 >/dev/null || fail "the top-level item was not recorded"
  bare=$(run_report "$p2" | sed -n '/^by epic:/p')
  assert_contains "$bare" "by epic: none — no item of this run recorded an epic" \
    "a run of items in no epic prints none, not a group of nulls"
}

case_report_theDelimiterRowCountsTheColumnTheHeaderNames() {
  # files: tools/loop/state.sh tools/loop/report.sh tools/pi-child-events.sh tools/tooling.json
  # The header gained a twentieth name and the row a twentieth cell, and the row between them is the one a renderer
  # draws the table's shape from: a delimiter that stops at nineteen makes every cell from the model column on land
  # one column left of its name (issue #972, review round 1).
  local d p f out head delim row
  d=$(scratch); p=$(new_project)
  cat > "$d/models.jsonl" <<'JSONL'
{"type":"session","version":3,"id":"s1"}
{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"/items/61/worker-prompt.md"}]}}
{"type":"turn_end","message":{"role":"assistant","model":"deepseek-v4.1-flash","usage":{"input":0,"output":0,"cacheRead":1000,"cacheWrite":0},"duration_ms":10}}
JSONL
  init_state "$p" 1 90
  printf '[{"issue":61,"class":"bug","verdict":"eligible","rank":1}]' | run_state "$p" queue >/dev/null
  run_state "$p" done 61 --result done --verdict closed --wall 42 --events "$d/models.jsonl" >/dev/null
  out=$(run_report "$p") || fail "the report failed"
  head=$(printf '%s\n' "$out" | grep '^| issue |' | head -1)
  delim=$(printf '%s\n' "$out" | grep '^|---' | head -1)
  row=$(printf '%s\n' "$out" | grep '^| #61 |' | head -1)
  [ -n "$head" ] && [ -n "$delim" ] && [ -n "$row" ] || fail "the table is missing one of its three shapes"
  assert_eq "$(printf '%s' "$head" | awk -F'|' '{print NF-2}')" \
    "$(printf '%s' "$delim" | awk -F'|' '{print NF-2}')" \
    "the delimiter names as many columns as the header, or every cell after the gap lands under the wrong name"
  assert_eq "$(printf '%s' "$head" | awk -F'|' '{print NF-2}')" \
    "$(printf '%s' "$row" | awk -F'|' '{print NF-2}')" \
    "and the row fills the column the header names"
}

# What an item spent its reading on is a line of the report (issue #1502). The report names what an item cost in clock,
# tools, tokens, calls and context, and nothing said what the spend was *on*: a child that opens `run.sh` and
# `state.sh` has spent ~75 000 of a 250 000-token window before it reasons, and six items of the night of 2026-12-18
# ended `too-wide` having changed one or two files. So the volume is printed per item, with the files that answered the
# most of it, and a state written before the figure existed says so rather than printing a zero.
case_report_theReadVolumeOfAnItemIsPrinted() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p sf out line
  p=$(new_project); sf=$(state_file "$p")
  init_state "$p" 2 90
  run_state "$p" done 21 --result done --verdict closed --change "fix-a-thing" >/dev/null ||
    fail "the closure was refused"
  # The figure the stream records, planted as the fold writes it: 214 933 characters over three paths, beside the
  # token count a state that recorded any spend carries (the two keys together are what tells a state written before
  # the volume existed apart from one that was read and holds none).
  jq '(.items = [ .items[] | if .issue == 21 then
        .metrics.tokens = 1000
        | .metrics.readChars = 214933
        | .metrics.readFiles = [{path:"tools/loop/run.sh", chars:175000},
                                {path:"tools/loop/state.sh", chars:39000},
                                {path:"tools/loop/child.sh", chars:900}]
        else . end ])' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf" || fail "could not plant the read volume"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed"
  line=$(printf '%s\n' "$out" | sed -n '/^  volume: /,+1p')
  [ -n "$line" ] || fail "the report prints no read volume: $out"
  assert_contains "$line" "214933 chars (~53733 tok) over 1 item" \
    "the volume is the characters every read answered, with the estimate the report's own convention makes"
  assert_contains "$line" "#21 214933 chars" "and the item it was spent by"
  assert_contains "$line" "run.sh 175000" "the file that answered the most is named first"
  assert_contains "$line" "state.sh 39000" "beside the second"
  assert_contains "$line" "child.sh 900" "and the third, so the line names what a child could not afford"
  # A state written before the figure existed says so, and one that was read and holds none does not: the two must not
  # print the same words, or a reader cannot tell "nobody read a file" from "this state is older than the question".
  jq '(.items = [ .items[] | del(.metrics.readChars, .metrics.readFiles) ])' "$sf" > "$sf.tmp" && mv "$sf.tmp" "$sf" ||
    fail "could not remove the figure"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed on a state older than the figure"
  assert_contains "$out" "the read volume is unrecorded — this state predates the figure" \
    "a state written before the field says so rather than printing a figure nobody measured"
  jq '(.items = [ .items[] | .metrics.readChars = null | .metrics.readFiles = null ])' "$sf" > "$sf.tmp" &&
    mv "$sf.tmp" "$sf" || fail "could not clear the figure"
  out=$(run_report "$p" 2>/dev/null) || fail "the report failed on a state with no read"
  assert_contains "$out" "volume: no item recorded a file read" \
    "and a state that was read and holds none says that, which is a different sentence"
}

# A branch the forge does not hold is wip nobody may land (issue #1765): the report reads its branches from
# the local repository, so a branch that was never published was named as a landing every pass. A branch the
# remote carries is still a landing, so the rule is about what the forge holds and not about silencing the arm.
case_report_aBranchTheForgeDoesNotHoldIsNoAction() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block
  p=$(new_project)
  init_state "$p" 2 90
  git -C "$p" switch -c fix/issue-21-local-wip >/dev/null 2>&1 || fail "could not create the unpublished branch"
  printf 'never published\n' > "$p/local-wip.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "wip: the local branch" >/dev/null 2>&1 || fail "could not commit on the unpublished branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" switch -c fix/issue-22-published >/dev/null 2>&1 || fail "could not create the published branch"
  printf 'published work\n' > "$p/published.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "the published work" >/dev/null 2>&1 || fail "could not commit on the published branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" push -q origin fix/issue-22-published >/dev/null 2>&1 || fail "could not push the published branch"
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_not_contains "$block" "land fix/issue-21-local-wip" \
    "a branch the forge does not hold is not named as a landing"
  assert_contains "$block" "land fix/issue-22-published" \
    "and a branch the forge holds with unlanded work is still named"
}

# An item already landed on the base is not a landing to make again (issue #1765): a stale branch carrying a
# competing implementation whose issue landed later was named every pass because only patch identity asked.
case_report_aLandedItemsBranchIsNoAction() {
  # files: tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out block
  p=$(new_project)
  local base
  base=$(git -C "$p" rev-parse HEAD)
  git -C "$p" switch -c fix/issue-23-stale "$base" >/dev/null 2>&1 || fail "could not create the stale branch"
  printf 'the competing implementation\n' > "$p/stale.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "the stale fix" >/dev/null 2>&1 || fail "could not commit on the stale branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  printf 'the landed fix\n' > "$p/landed.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "feat: the landed fix (#23)" >/dev/null 2>&1 || fail "could not commit the landing"
  git -C "$p" switch -c fix/issue-24-open >/dev/null 2>&1 || fail "could not create the open branch"
  printf 'open work\n' > "$p/open.txt"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -qm "the open work" >/dev/null 2>&1 || fail "could not commit on the open branch"
  git -C "$p" switch main >/dev/null 2>&1 || fail "could not switch back to main"
  git -C "$p" push -q origin fix/issue-23-stale fix/issue-24-open >/dev/null 2>&1 || fail "could not push the branches"
  init_state "$p" 2 90
  out=$(run_report "$p") || fail "the report failed"
  block=$(actions_block "$out")
  assert_not_contains "$block" "land fix/issue-23-stale" \
    "a branch whose item is already landed on the base is not named as a landing"
  assert_contains "$block" "land fix/issue-24-open" \
    "and a branch whose item has not landed is still named"
}
