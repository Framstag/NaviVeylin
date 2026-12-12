#!/usr/bin/env bash
# The cases of group `block`, a block arm's verdict (issue #1169, #1316): each class is one function over the step's
# record, returning the class and the reason its site writes and writing no global, so a class can be proved on its own;
# the sites themselves call `step_classify` and let it write the verdict (issue #1317).
#
# The four sites `class_outside_write` answers, and the reason each wrote when the class landed —
# `tools/loop/review-arm.sh:107` (the review round), `tools/loop/run.sh` (a child the run started), `run.sh` (the round-2
# worker) and `run.sh` (the round-2 tail worker). What is held here is the class's return against the text those sites
# write through the classifier now.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'block#outsideWriteIsOneFunctionOfTheRecord'
  printf '%s\n' 'block#unverifiedAndChildFailedAreFunctionsOfTheRecord'
  printf '%s\n' 'block#theSingleSiteClassesAreFunctionsOfTheRecord'
  printf '%s\n' 'block#theClassifierAnswersEverySiteThatBlocks'
  printf '%s\n' 'block#theClassifierWritesTheVerdictItsClassReturns'
}

case_block_outsideWriteIsOneFunctionOfTheRecord() {
  # files: tools/loop/evidence.sh
  local dir probe out code
  dir=$(scratch)
  probe="$dir/block-outside-write.sh"
  # The record the four sites decide on, staged: the child that stopped the item, the difference the run recorded and
  # the process it could tie to that difference. The probe is a script of its own so the three globals `block` writes
  # are read in a shell the case did not already dirty, which is how the record's own case takes it.
  cat > "$probe" <<'PROBE'
#!/usr/bin/env bash
set -uo pipefail
here="$LOOP_ENGINE"
source "$LOOP_ENGINE/evidence.sh"
step_input_read "" "" "" "" "" "$1" "$2" "$3"
for site in review-round child round-2-worker round-2-tail; do
  outcome=""; stop_reason=""; blocked_reason=""; review_verdict=""
  out=$(class_outside_write "$site"); code=$?
  cls=${out%%$'\n'*}; reason=${out#*$'\n'}
  printf 'site=%s code=%s class=%s reason=%s\n' "$site" "$code" "$cls" "$reason"
  printf 'wrote site=%s outcome=%s stop=%s reason=%s verdict=%s\n' \
    "$site" "$outcome" "$stop_reason" "$blocked_reason" "$review_verdict"
done
class_outside_write no-such-site >/dev/null 2>&1
printf 'unknown code=%s\n' "$?"
PROBE

  out=$( bash "$probe" worker ' M tools/loop/evidence.sh' 'the worker pid' 2>&1 ); code=$?
  assert_eq 0 "$code" "the class answers each site of its own class: $out"

  # The four reasons, verbatim: the wording differs by who wrote, the facts come from the record.
  assert_contains "$out" \
    "site=review-round code=0 class=outside-write reason=the review round was discarded: the project's own tree changed while the reviewer ran —  M tools/loop/evidence.sh (attributed to this round: the worker pid)" \
    "the review round's reason is the one its site writes"
  assert_contains "$out" \
    "site=child code=0 class=outside-write reason=the worker wrote outside the worktree — the project's own tree changed while it ran:  M tools/loop/evidence.sh (attributed to this child: the worker pid)" \
    "a child's reason names the child the record carries"
  assert_contains "$out" \
    "site=round-2-worker code=0 class=outside-write reason=the round-2 worker wrote outside the worktree — the project's own tree changed while it ran:  M tools/loop/evidence.sh" \
    "the round-2 worker's reason carries no attribution, because its site reads no attributed process"
  assert_contains "$out" \
    "site=round-2-tail code=0 class=outside-write reason=the round-2 tail worker wrote outside the worktree — the project's own tree changed while it ran:  M tools/loop/evidence.sh (attributed to this child: the worker pid)" \
    "and the round-2 tail worker's reason carries its own"
  assert_contains "$out" 'unknown code=2' "a site the class does not know is a refusal, never a guessed reason"

  # The verdict is returned, not written: the three globals `block` sets and the review's verdict are as they were.
  assert_eq 4 "$(printf '%s\n' "$out" | grep -c '^wrote site=[a-z0-9-]* outcome= stop= reason= verdict=$' || true)" \
    "the class writes no global, on any of the four sites"
}

case_block_unverifiedAndChildFailedAreFunctionsOfTheRecord() {
  # files: tools/loop/evidence.sh
  # Issue #1319 (#1169's fourth child): the two classes the run's own report arms reach — `unverified`, whose two
  # sites claim a result nothing carried, and `child-failed`, whose two name the child that exited or the phase that
  # answered nothing — in the shape `class_outside_write` set. The four sites are `tools/loop/run.sh:1626` (a child
  # that exited non-zero), `run.sh:1655` (the phase's own failure line), `run.sh:1669` (a gate claim the tally
  # directory does not hold) and `run.sh:1671` (a cited test result with no evidence carried), and each calls the
  # classifier now, so what is held here is the class's return against the text those four write.
  local dir probe out code
  dir=$(scratch)
  probe="$dir/block-unverified-child-failed.sh"
  # The record the four sites decide on, staged: the child that stopped the item and the code it exited with, the
  # phase's own failure line, and the tally directory a gate claim names. The probe is a script of its own so the
  # three globals `block` writes are read in a shell the case did not already dirty, which is how the record's own
  # case takes it.
  cat > "$probe" <<'PROBE'
#!/usr/bin/env bash
set -uo pipefail
here="$LOOP_ENGINE"
source "$here/evidence.sh"
# <report> <tally> <tree> <retries child start> <retries answer empty> <child> <write note> <write attributed>,
# then <commit status> <commit words> <head> <write clause> <change seen> <pre-gate refusal> <named nothing>,
# then <rounds> <round cap> <gate field>, then the three sources this change adds: <child exit> <phase failure>
# <gate tally>.
step_input_read "" "" "" "" "" "$1" "" "" "" "" "" "" "" "" "" "" "" "" "$2" "$3" "$4"
outcome="untouched"; stop_reason="untouched"; blocked_reason="untouched"
for site in gate-claim cited-evidence; do
  printf 'unverified %s -> %s\n' "$site" "$(class_unverified "$site" | paste -sd'|' -)"
done
for site in child-exited phase-failure; do
  printf 'child-failed %s -> %s\n' "$site" "$(class_child_failed "$site" | paste -sd'|' -)"
done
class_unverified no-such-site >/dev/null 2>&1 || printf 'unknown-unverified %s\n' "$?"
class_child_failed no-such-site >/dev/null 2>&1 || printf 'unknown-child-failed %s\n' "$?"
printf 'globals %s/%s/%s\n' "$outcome" "$stop_reason" "$blocked_reason"
PROBE
  out=$( bash "$probe" worker 3 'the gate phase wrote nothing' "$dir/tally" 2>&1 ); code=$?
  assert_eq 0 "$code" "the class answers each site of its own class: $out"

  # The four reasons, verbatim: the facts come from the record, the wording is the arm's.
  assert_contains "$out" \
    "child-failed child-exited -> child-failed|the worker process exited 3" \
    "the child's reason names the child and the code the record carries"
  assert_contains "$out" \
    "child-failed phase-failure -> child-failed|the gate phase wrote nothing" \
    "the phase's reason is the failure line the record carries"
  assert_contains "$out" \
    "unverified gate-claim -> unverified|the report claims a gate result but the gate's tally directory holds no XML ($dir/tally)" \
    "the gate-claim site's reason names the tally directory the record carries"
  assert_contains "$out" \
    "unverified cited-evidence -> unverified|the change cites a test result but carries no evidence in its own evidence/ directory" \
    "the cited-evidence site's reason is the one the arm writes"
  assert_contains "$out" 'unknown-unverified 2' "a site the class does not know is a refusal, never a guessed reason"
  assert_contains "$out" 'unknown-child-failed 2' "and the second class refuses its own"

  # A fact the record does not carry is the wording the arm falls back to, not an empty parenthesis.
  out=$( bash "$probe" worker 3 '' '' 2>&1 ); code=$?
  assert_eq 0 "$code" "the record carries nothing, and the class still answers: $out"
  assert_contains "$out" \
    "unverified gate-claim -> unverified|the report claims a gate result but the gate's tally directory holds no XML (no LOOP_GATE_TALLY_DIR is named)" \
    "a gate claim whose tally the record does not carry says so in the arm's own words"
  assert_contains "$out" 'child-failed phase-failure -> child-failed|' \
    "a phase failure the record does not carry is the empty reason, never a guessed one"

  # The verdict is returned, not written: the three globals `block` sets are as they were, on both runs.
  assert_contains "$out" 'globals untouched/untouched/untouched' \
    "the class writes no global, on any of the four sites"
}

case_block_theSingleSiteClassesAreFunctionsOfTheRecord() {
  # files: tools/loop/evidence.sh
  # Issue #1320 (#1169's fifth child): the five classes whose arm writes one sentence at one site, in the shape
  # `class_outside_write` set — one function per class, every fact through `step_input_field`, the verdict printed for
  # the caller, no global written. The five reasons are the arms' own, byte for byte (`close-arm.sh:25`,
  # `review-arm.sh:52`, `review-arm.sh:98`, `run.sh:1649`, `run.sh:1986`), so what is held here is each class's answer
  # against the text its site writes now.
  local dir probe out code
  dir=$(scratch)
  probe="$dir/block-single-site.sh"
  # The record the five sites decide on: the sources the arms already carry, then the four this change adds — the branch
  # the merge refused, the round the reviewer's report never arrived for, the item's root cause and the gate claim the
  # report carried. The probe is a script of its own so the three globals `block` writes are read in a shell the case did
  # not already dirty.
  cat > "$probe" <<'PROBE'
#!/usr/bin/env bash
set -uo pipefail
here="$LOOP_ENGINE"
source "$here/evidence.sh"
step_input_read "" "" "" 2 1 worker "" "" "" "" "" "" "" "" "" "" "" "" "" "" "" "${1:-}" "${2:-}" "${3:-}" "${4:-}"
outcome="untouched"; stop_reason="untouched"; blocked_reason="untouched"
printf 'unmergeable close-merge -> %s\n' "$(class_unmergeable close-merge | paste -sd'|' -)"
printf 'unanswered review-cut-twice -> %s\n' "$(class_unanswered review-cut-twice | paste -sd'|' -)"
printf 'reviewer-wrote review-round -> %s\n' "$(class_reviewer_wrote review-round | paste -sd'|' -)"
printf 'contradicted falsified-claim -> %s\n' "$(class_contradicted falsified-claim | paste -sd'|' -)"
printf 'child-blocked item-blocked -> %s\n' "$(class_child_blocked item-blocked | paste -sd'|' -)"
class_unmergeable no-such-site >/dev/null 2>&1 || printf 'unknown-unmergeable %s\n' "$?"
class_unanswered no-such-site >/dev/null 2>&1 || printf 'unknown-unanswered %s\n' "$?"
class_reviewer_wrote no-such-site >/dev/null 2>&1 || printf 'unknown-reviewer-wrote %s\n' "$?"
class_contradicted no-such-site >/dev/null 2>&1 || printf 'unknown-contradicted %s\n' "$?"
class_child_blocked no-such-site >/dev/null 2>&1 || printf 'unknown-child-blocked %s\n' "$?"
printf 'globals %s/%s/%s\n' "$outcome" "$stop_reason" "$blocked_reason"
PROBE
  out=$( bash "$probe" loop/1320-a round-2 'the delta is too wide' 'tests=1 failures=0' 2>&1 ); code=$?
  assert_eq 0 "$code" "the five classes answer the site of their own: $out"

  # The five reasons, verbatim: the facts come from the record, the wording is the arm's.
  assert_contains "$out" \
    "unmergeable close-merge -> unmergeable|the branch loop/1320-a could not be merged onto the base, so the item is not closed on work that is not in the tree" \
    "the merge's reason names the branch the record carries"
  assert_contains "$out" \
    "unanswered review-cut-twice -> unanswered|the reviewer's report was cut short twice — the round round-2 answer never arrived, so no reviewer refused this change" \
    "the cut-short reason names the round the record carries"
  assert_contains "$out" \
    'reviewer-wrote review-round -> reviewer-wrote|the review round was discarded: the working tree changed while the reviewer ran' \
    "a round the reviewer wrote through is the reason its site writes"
  assert_contains "$out" \
    'contradicted falsified-claim -> contradicted|the falsification claimed an unchanged tree, but the tree moved during its review — a change exists, so the item is not mis-diagnosed' \
    "and a falsification the moved tree contradicts is its own sentence"
  assert_contains "$out" \
    "child-blocked item-blocked -> child-blocked|the delta is too wide — the item's verdict is blocked — the gate reported tests=1 failures=0" \
    "the blocked item's reason carries the root cause and the gate claim the record carries"
  assert_contains "$out" 'unknown-unmergeable 2' "a site the class does not know is a refusal, never a guessed reason"
  assert_contains "$out" 'unknown-unanswered 2' "and the second class refuses its own"
  assert_contains "$out" 'unknown-reviewer-wrote 2' "and the third"
  assert_contains "$out" 'unknown-contradicted 2' "and the fourth"
  assert_contains "$out" 'unknown-child-blocked 2' "and the fifth"

  # A fact the record does not carry is the arm's own sentence without it, not an empty clause: the branch falls back
  # to `unknown` the way the uncommitted class's HEAD does, and the root cause and the gate claim simply drop out.
  out=$( bash "$probe" '' '' '' '' 2>&1 ); code=$?
  assert_eq 0 "$code" "the record carries nothing, and the five classes still answer: $out"
  assert_contains "$out" \
    'unmergeable close-merge -> unmergeable|the branch unknown could not be merged onto the base, so the item is not closed on work that is not in the tree' \
    "a branch the record does not carry is named as unknown, never as an empty word"
  assert_contains "$out" 'child-blocked item-blocked -> child-blocked|the item'"'"'s verdict is blocked' \
    "a root cause and a gate claim the record does not carry leave the sentence without either clause"

  # The verdict is returned, not written: the three globals `block` sets are as they were, on both runs.
  assert_contains "$out" 'globals untouched/untouched/untouched' \
    "no class writes a global: the three the arms used to set are exactly as they were before the call"
}

case_block_theClassifierAnswersEverySiteThatBlocks() {
  # files: tools/loop/ tools/loop/block-classes.tsv
  # Issue #1317 (#1169's third and last child): the nineteen sites that block an item call one classifier, and the table
  # says which of them have moved. It is read in both directions, the way every other table of the engine is read: a call
  # of `step_classify` that no row names is refused, and a row that no call carries is refused.
  local out d calls
  out=$(block_class_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every block site is a row of the table and every row is a site that calls the classifier: $out"

  # The engine really carries nineteen call sites, one per (class, site): a table that agrees with nothing cannot pass.
  calls=$(grep -hoE 'step_classify [a-z-]+ [a-z0-9-]+' "$LOOP_ENGINE"/*.sh 2>/dev/null \
    | awk '{print $2" "$3}' | sort -u)
  assert_eq 19 "$(printf '%s\n' "$calls" | grep -c .)" \
    "the engine calls the classifier at nineteen sites, one per class and site: $calls"

  # One file and one table, agreeing, then missing on each side in turn.
  d=$(scratch)
  printf '  step_classify uncommitted tree-at-base write_clause=""\n' > "$d/run.sh"
  printf '# class\tsites\tfiles\nuncommitted\ttree-at-base\trun.sh\n' > "$d/block-classes.tsv"
  out=$(block_class_refusals "$d")
  assert_eq "" "$out" "one site and one row for it agree: $out"

  printf '  step_classify uncommitted tree-at-base write_clause=""\n  step_classify uncommitted no-archived-change\n' \
    > "$d/run.sh"
  out=$(block_class_refusals "$d")
  assert_contains "$out" \
    'block-classes.tsv: run.sh calls step_classify uncommitted no-archived-change and the table has no row for that site' \
    "a site no row names is refused, by file, class and site: $out"

  printf '  step_classify uncommitted tree-at-base write_clause=""\n' > "$d/run.sh"
  printf '# class\tsites\tfiles\nuncommitted\ttree-at-base no-archived-change\trun.sh\n' > "$d/block-classes.tsv"
  out=$(block_class_refusals "$d")
  assert_contains "$out" \
    'block-classes.tsv: the row for uncommitted declares the site no-archived-change and no engine file calls step_classify uncommitted no-archived-change' \
    "a row no site carries is refused, by class and site: $out"

  # The row's own files column is read too: a site in a file the row does not name is the same disagreement.
  printf '  step_classify uncommitted tree-at-base write_clause=""\n' > "$d/run.sh"
  printf '  step_classify uncommitted tree-at-base write_clause=""\n' > "$d/other.sh"
  printf '# class\tsites\tfiles\nuncommitted\ttree-at-base\trun.sh\n' > "$d/block-classes.tsv"
  out=$(block_class_refusals "$d")
  assert_contains "$out" 'the row for uncommitted declares run.sh, which does not carry the site tree-at-base' \
    "a site the row's files column does not name is refused: $out"
  return 0
}

case_block_theClassifierWritesTheVerdictItsClassReturns() {
  # files: tools/loop/evidence.sh
  # The one entry point: it fills the record from the fields the site gives, calls the class function and writes the
  # three globals `block` writes from the verdict it returned — so no site builds a reason of its own any more.
  local dir probe out code
  dir=$(scratch)
  probe="$dir/classify.sh"
  cat > "$probe" <<'PROBE'
#!/usr/bin/env bash
set -uo pipefail
here="$LOOP_ENGINE"
source "$here/evidence.sh"
outcome="untouched"; stop_reason="untouched"; blocked_reason="untouched"
step_classify uncommitted commit-refused commit_status="128" commit_words="hooks refused" head="abc123 (base def456)"
printf 'verdict %s/%s/%s\n' "$outcome" "$stop_reason" "$blocked_reason"
printf 'ungiven %s\n' "$(step_input_field child)"
outcome="untouched"; stop_reason="untouched"; blocked_reason="untouched"
step_classify outside-write round-2-tail outside_write_note="the tree moved outside the worktree" \
  outside_write_attributed="pid 4242"
printf 'attributed %s/%s\n' "$stop_reason" "$blocked_reason"
for bad in 'no-such-class item-blocked' 'uncommitted no-such-site' 'uncommitted tree-at-base no_such_field=1'; do
  outcome="untouched"; stop_reason="untouched"; blocked_reason="untouched"
  # shellcheck disable=SC2086
  step_classify $bad >/dev/null 2>&1; rc=$?
  printf 'refused %s -> %s %s/%s/%s\n' "$bad" "$rc" "$outcome" "$stop_reason" "$blocked_reason"
done
PROBE
  out=$( bash "$probe" 2>&1 ); code=$?
  assert_eq 0 "$code" "the classifier answers the sites of a class: $out"
  assert_contains "$out" \
    "verdict blocked/uncommitted/end-item's commit was refused (status 128): hooks refused — the tree stands uncommitted at HEAD abc123 (base def456)" \
    "the three globals are the verdict the class returned, not a sentence the site built"
  assert_contains "$out" 'ungiven null' \
    "a field the site does not give is null, never an empty string"
  assert_contains "$out" \
    'attributed outside-write/the round-2 tail worker wrote outside the worktree — the project'"'"'s own tree changed while it ran: the tree moved outside the worktree (attributed to this child: pid 4242)' \
    "a second class is answered with the attribution its record carries"
  assert_contains "$out" \
    'refused no-such-class item-blocked -> 2 untouched/untouched/untouched' \
    "a class no function answers for is refused and writes no global"
  assert_contains "$out" 'refused uncommitted no-such-site -> 2 untouched/untouched/untouched' \
    "a site the class does not know is refused and writes no global"
  assert_contains "$out" \
    'refused uncommitted tree-at-base no_such_field=1 -> 2 untouched/untouched/untouched' \
    "a field the record does not carry is refused and writes no global"
  return 0
}
