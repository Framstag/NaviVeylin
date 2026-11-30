#!/usr/bin/env bash
# The `phase#` cases — bodies only (issue #1130). the phase split.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

# One call carries what the child re-reads its prompt and the work package to rebuild: the phase's own checklist, the
# item and the change the run asked for, where the tree stands, the last gate verdict with its case counts, the paths
# the phase is expected to change, and the item's own text inside the delimiters it was rendered with. The checklist is
# the prompt's own section — one home for it — so what the call prints is what a second read of that file would say.
case_phase_oneCallPrintsThePhaseState() {
  # files: tools/loop/phase.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local phase p wt out status
  phase="$LOOP_PROJECT_ROOT/tools/loop/phase.sh"
  [ -f "$phase" ] || fail "nothing prints the phase state in one call: tools/loop/phase.sh is not in the tree (issue #688)"
  # This case asserts the shape of the whole answer, so it runs with the bound off — its own answer, not the project's
  # recorded figure: a cut it did not ask for would leave the verdict to the length of the fixture's root, which is the
  # defect `phase#theIdentitySurvivesTheBoundOnAnyRoot` owns (issue #927). It is exported here so every invocation
  # below carries it; the case runs in a subshell, so no other case sees it.
  export LOOP_TOOL_RESULT_MAX_CHARS=0
  p=$(phase_fixture)
  wt="$p/.pi/worktrees/item"

  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" A 2>&1 ); status=$?
  assert_eq "0" "$status" "one call prints the phase state: $out"
  assert_contains "$out" 'LOOP-PHASE: A — root cause and the red test' \
    "the phase is named with the heading its own checklist carries: $out"
  assert_contains "$out" 'ITEM: #688 fix-issue-688-loop-spend' "the item and the change the run asked for are named: $out"
  assert_contains "$out" 'the state records phase A' "and the phase the run recorded is printed beside the one asked for: $out"
  # The checklist is the phase's own section of the prompt, so a phase's items arrive without a second read of it.
  assert_contains "$out" '3. Produce the **red test**' "the phase's own checklist is printed: $out"
  assert_contains "$out" '5. Count the surface before the plan is fixed.' "every item of it, not only the first: $out"
  assert_not_contains "$out" '## Phase B' "and only this phase's section of it: $out"
  # Where the tree stands, read live from the tree the item's work lands in.
  assert_contains "$out" 'GIT: branch fix/issue-688-loop-spend · HEAD ' "the branch and HEAD are printed: $out"
  assert_contains "$out" '· ahead 1 · behind 0' "with the item's commits ahead of the recorded base: $out"
  assert_contains "$out" 'DIRTY: 1 path(s): dirty.txt' "and the paths the tree has dirty: $out"
  # The last gate verdict the item's stream records, with the case counts it recorded.
  assert_contains "$out" 'GATE: green — tests=256 failures=0 errors=0' "the last gate verdict is the one printed: $out"
  assert_not_contains "$out" 'failures=3' "and not the round before it: $out"
  assert_not_contains "$out" 'LOOP-GATE-STEP' "nor a step bound for a verdict: $out"
  # The work package — identity from its own lines, and the item's text inside the delimiters it was rendered with.
  assert_contains "$out" 'fingerprint 0123456789abcdef' "the package's fingerprint is printed with it: $out"
  assert_contains "$out" 'provenance issue #688' "and its provenance: $out"
  assert_contains "$out" '<<<ISSUE_TEXT' "the item's text stays inside its delimiters: $out"
  assert_contains "$out" '- **What it owes**' "and is printed as it stands: $out"
  assert_contains "$out" 'PATHS: none yet' "the paths phase A is expected to change are named: $out"

  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" C 2>&1 )
  assert_contains "$out" 'PATHS: openspec/changes/fix-issue-688-loop-spend/ — proposal.md' \
    "the phase that plans the change names the change's own files: $out"
  assert_contains "$out" 'always — ' "and the item's evidence copies are named for every phase: $out"

  # Phase F is the tail child's phase (issue #744), so its checklist is read from that child's own prompt: the
  # process that is handed the phase is the process whose prompt states it, and the file the call names is that one.
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" F 2>&1 )
  assert_contains "$out" 'LOOP-PHASE: F' "phase F is a phase of the run: $out"
  assert_contains "$out" "CHECKLIST: $LOOP_ENGINE/prompts/worker-tail.md" \
    "and its checklist is the tail child's own prompt: $out"
  assert_contains "$out" '1. **Read the gate result you were handed, and never re-run it.**' \
    "whose items are printed as they stand: $out"
  # …and the section is that phase's alone, and it archives nothing: the change is completed before the gate
  # (issue #837), so the tail's checklist carries the evidence-only rule and never an archive step, nor the apply step
  # of the prompt whose child has already ended.
  assert_not_contains "$out" 'Archive the change' "the tail archives nothing, so no archive step is printed: $out"
  assert_contains "$out" 'writes no path outside' "and its evidence-only rule is printed: $out"
  assert_not_contains "$out" 'Use the apply and verification skills' "and no other phase's items: $out"

  # Phase E is the gate child's phase (issue #758): the run defers the gate to that child, so its checklist is read
  # from the prompt that child is started from — the same rule phase F follows since #744.
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" E 2>&1 ); status=$?
  assert_eq "0" "$status" "phase E is a phase of the run: $out"
  assert_contains "$out" "CHECKLIST: $LOOP_ENGINE/prompts/worker-gate.md" \
    "and its checklist is the gate child's own prompt: $out"
  assert_contains "$out" '1. **Apply the findings, if there are any, and nothing else.**' \
    "whose items are printed as they stand: $out"
  assert_not_contains "$out" 'Use the apply and verification skills' "and no other phase's items: $out"

  # A phase no prompt carries a section for says so rather than inventing a checklist, and a phase outside the set
  # the run records a step against is a usage error.
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" bash "$phase" prescreen 2>&1 ); status=$?
  assert_eq "0" "$status" "a phase with no section of its own is still a phase of the run: $out"
  assert_contains "$out" 'the prompt carries no section for phase prescreen' "and the absence is named instead of invented: $out"
  out=$( cd "$p" && LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" bash "$phase" Z 2>&1 ); status=$?
  assert_eq "2" "$status" "a phase outside the recorded set is a usage error: $out"
  assert_contains "$out" 'is not one of prescreen A B C D E F' "and the refusal names the set: $out"
  out=$( cd "$p" && LOOP_STATE_FILE="$p/no-such-state.json" bash "$phase" A 2>&1 ); status=$?
  assert_eq "2" "$status" "a run that has written no state is refused instead of printed as empty: $out"
  assert_contains "$out" 'has written no state' "and the refusal says what is missing: $out"
  return 0
}
# The bound is a rule about the tail (issue #660), and this tool owes it like the others: the answer is printed once and
# re-read by every later turn, so one long work package would cost what the three calls it replaced cost together. The
# number is the project's recorded `LOOP_TOOL_RESULT_MAX_CHARS` — one home for it — and a cut says it is a cut, because
# a reader who cannot tell a short answer from a truncated one re-runs the call.
#
# What the answer keeps is the phase state and the package's head, so the fixture is asked of a phase whose state leaves
# room for that head (issue #915). Phase A prints its own checklist — 2 630 bytes of the 4 000 the project then recorded — and
# with the ten state lines before it the kept window (the bound less the 262-byte notice) ends inside the package's
# `<<<ISSUE_TEXT` delimiter: 3 696 bytes reach the delimiter and its line plus `PKG-LINE-001` need 27 bytes more than
# the window has, so the
# head this case asserts could not be there whatever the fixture's package said. A phase the prompt carries no section
# for prints one line instead of a checklist, which is the same answer at 2.6 kB less, and the rule asserted is unchanged —
# the state survives, the package's head survives, the tail it could not show is not there.
case_phase_aResultOverTheBoundIsCutAndNamed() {
  # files: tools/loop/phase.sh tools/loop/prompts/worker.md tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local phase p wt out size recorded status
  phase="$LOOP_PROJECT_ROOT/tools/loop/phase.sh"
  [ -f "$phase" ] || fail "nothing bounds a phase question: tools/loop/phase.sh is not in the tree (issue #688)"
  p=$(phase_fixture)
  wt="$p/.pi/worktrees/item"
  # A work package far over any bound this project records, every line named by its number so the tail a cut leaves out
  # can be asserted by its text.
  {
    printf -- '---- issue work package ----\nfingerprint: 0123456789abcdef\nprovenance: issue #688\nissue: #688\ntitle: a long package\n<<<ISSUE_TEXT\n'
    awk 'BEGIN { for (i = 1; i <= 300; i++) printf "PKG-LINE-%03d %s\n", i, "0123456789012345678901234567890123456789" }'
    printf 'ISSUE_TEXT\n---- end issue work package ----\n'
  } > "$p/.pi/issue-loop/items/688/work-package.md"
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"

  ( cd "$p" && env -u LOOP_TOOL_RESULT_MAX_CHARS LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" \
      bash "$phase" prescreen ) > "$p/recorded.txt" 2>&1
  size=$(wc -c < "$p/recorded.txt" | tr -d ' ')
  out=$(cat "$p/recorded.txt")
  [ "$size" -le "$recorded" ] || fail "the answer carried $size characters against the recorded bound of $recorded"
  assert_contains "$out" 'PHASE-BOUND' "a cut answer says it was cut: $out"
  assert_contains "$out" 'LOOP-PHASE: prescreen' "and the phase state the call exists for survives the cut: $out"
  assert_contains "$out" 'GIT: branch fix/issue-688-loop-spend' "the tree it stands in survives it too: $out"
  assert_contains "$out" '<<<ISSUE_TEXT' "the package's own opening delimiter is part of the answer: $out"
  assert_contains "$out" 'PKG-LINE-001' "the package's head is part of the answer: $out"
  assert_not_contains "$out" 'PKG-LINE-300' "the tail it could not show is not there: $out"

  ( cd "$p" && LOOP_TOOL_RESULT_MAX_CHARS=900 LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" \
      bash "$phase" prescreen ) > "$p/env.txt" 2>&1
  size=$(wc -c < "$p/env.txt" | tr -d ' ')
  [ "$size" -le 900 ] || fail "a bound the environment names is not the one applied: $size characters against 900"
  assert_contains "$(cat "$p/env.txt")" 'PHASE-BOUND' "and the answer says which bound cut it"

  ( cd "$p" && LOOP_TOOL_RESULT_MAX_CHARS=0 LOOP_STATE_FILE="$p/.pi/issue-loop/run.json" LOOP_WORKTREE="$wt" \
      bash "$phase" prescreen ) > "$p/unbounded.txt" 2>&1
  size=$(wc -c < "$p/unbounded.txt" | tr -d ' ')
  [ "$size" -gt "$recorded" ] || fail "no bound was recorded as $recorded characters and the whole answer is $size"
  assert_contains "$(cat "$p/unbounded.txt")" 'PKG-LINE-300' "with no bound the whole answer is printed"
  assert_not_contains "$(cat "$p/unbounded.txt")" 'PHASE-BOUND' "and nothing is said about a bound it never met"
  return 0
}
# The bound may take the tail and never the identity (issue #927). A child handed an answer whose `fingerprint` never
# printed cannot tell which package it works from, and the answer cannot either: on a deep worktree root the head was
# absolute paths — the checklist's, the gate's stream, the package and the evidence directory — so the 4 000 the
# project then recorded ran out inside the `PACKAGE:` line and the fingerprint line never printed. The same case passed on
# a short project root and was red in every worktree the loop runs in, so the verdict was decided by the length of a
# root. Two halves are asserted here, on the same fixture at two root depths:
#
#   the identity  the phase, the item, the package's fingerprint, provenance and acceptance title, its path, the gate
#                 line and the paths a phase writes are printed before the two sections a cut may take, so a bound the
#                 case pins itself leaves them all in the answer.
#   the root      every path under the root is printed relative to the `ROOT:` line, which is the only line that
#                 carries the root at all — so a deeper root costs the answer one line and not one prefix per path, and
#                 the absolute form is that line's value plus any path printed below it.
#
# The bound is pinned here rather than inherited from `loop.conf`: a case that reads the recorded figure measures
# whatever number the project last wrote, which is how this one measured nothing on the short root (issue #915's rule
# from the other side). 2 000 is 1.7 times the identity's measured head — 872 bytes on a 35-character fixture root —
# so it is loose enough that a root several times deeper than any this suite creates still leaves the identity inside
# it, and tight enough that the order cannot be the pre-#927 one: the checklist alone is over 2 600 bytes, so an
# answer that printed it before the identity has no fingerprint at 2 000 whatever the root.
case_phase_theIdentitySurvivesTheBoundOnAnyRoot() {
  # files: tools/loop/phase.sh tools/loop/prompts/worker.md tools/loop/prompts/worker-gate.md tools/loop/prompts/worker-tail.md tools/loop/loop.conf tools/loop/lib.sh tools/loop/state.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-child-events.sh tools/tooling.json
  local phase pinned deep recorded out
  phase="$LOOP_ENGINE/phase.sh"
  [ -f "$phase" ] || fail "nothing prints the phase state in one call: tools/loop/phase.sh is not in the tree (issue #927)"
  pinned=2000

  # One fixture, one bound: what the answer must carry whatever the root it was asked on is, and what it must not
  # spend the bound on.
  identity_at() { # <label> <project root> <bound> → the identity lines, of an answer cut at that bound
    local label="$1" root="$2" bound="$3" wt out size lines
    wt="$root/.pi/worktrees/item"
    out=$( cd "$root" && LOOP_TOOL_RESULT_MAX_CHARS="$bound" LOOP_STATE_FILE="$root/.pi/issue-loop/run.json" \
      LOOP_WORKTREE="$wt" bash "$phase" A 2>&1 )
    size=$(printf '%s' "$out" | wc -c)
    [ "$size" -le "$bound" ] || fail "$label: the answer carried $size characters against the pinned bound of $bound"
    assert_contains "$out" 'PHASE-BOUND' "$label: an answer this bound cuts says it was cut: $out"
    assert_contains "$out" 'fingerprint 0123456789abcdef' "$label: the package's fingerprint survives the cut: $out"
    assert_contains "$out" 'provenance issue #688' "$label: and its provenance: $out"
    assert_contains "$out" 'ACCEPTANCE: the phase state is three calls away' "$label: and the title it is accepted against: $out"
    assert_contains "$out" 'PACKAGE: .pi/issue-loop/items/688/work-package.md' "$label: with a path that names the package: $out"
    assert_contains "$out" 'GATE: green — tests=256 failures=0 errors=0' "$label: the last gate verdict the item's stream records: $out"
    assert_contains "$out" 'GATE: green — tests=256 failures=0 errors=0 — the last gate line .pi/issue-loop/items/688/events.jsonl records' \
      "$label: with the stream's own path, relative to the root: $out"
    assert_contains "$out" 'PATHS: the item evidence copies, always — .pi/issue-loop/items/688' "$label: and the evidence directory: $out"
    assert_contains "$out" "ROOT: $root · a path under it is printed relative to it" \
      "$label: beside the root those paths resolve against, which is the absolute form of every one of them: $out"
    lines=$(printf '%s\n' "$out" | grep -cF -- "$root")
    assert_eq "1" "$lines" "$label: the root is printed once and no other line carries it, so a deep root costs the answer one line"
    return 0
  }

  root=$(phase_fixture)
  identity_at "on the suite's own fixture root" "$root" "$pinned"

  # The same fixture under a root long enough to have taken the identity from the recorded bound before #927: what the
  # cut costs must not be a function of how deep the tree sits, so the depth is pinned as the fact this half proves.
  deep="$LOOP_TMP/deep-root-$(printf 'x%.0s' $(seq 1 80))"
  mkdir -p "$deep" || fail "could not create a deep root beside the suite's scratch tree"
  root=$( LOOP_CASE_TMP="$deep" phase_fixture )
  [ "${#root}" -gt 120 ] || fail "the fixture root is ${#root} characters — too short to stand in for a deep tree"
  identity_at "on a ${#root}-character fixture root" "$root" "$pinned"

  # …and the recorded bound the project cuts its answers at, which is the one the issue measured: on that deep root
  # the identity is printed, because it is printed before the checklist rather than after it.
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  out=$( cd "$root" && env -u LOOP_TOOL_RESULT_MAX_CHARS LOOP_STATE_FILE="$root/.pi/issue-loop/run.json" \
    LOOP_WORKTREE="$root/.pi/worktrees/item" bash "$phase" A 2>&1 )
  assert_contains "$out" 'fingerprint 0123456789abcdef' \
    "at the recorded $recorded-character bound and on this deep root the fingerprint is still printed: $out"
  return 0
}
