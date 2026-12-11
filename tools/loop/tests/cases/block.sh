#!/usr/bin/env bash
# The cases of group `block`, a block arm's verdict (issue #1169, #1316): each class is one function over the step's
# record, returning the class and the reason the arm writes and writing no global, so a class can be proved and
# re-homed one at a time.
#
# The four sites `class_outside_write` answers, and the reason each writes today — `tools/loop/review-arm.sh:107` (the
# review round), `tools/loop/run.sh:1636` (a child the run started), `tools/loop/run.sh:1915` (the round-2 worker) and
# `tools/loop/run.sh:1921` (the round-2 tail worker). The arms keep their own writes until #1169-c re-homes them, so
# what is held here is the class's return against the text those four sites write now.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'block#outsideWriteIsOneFunctionOfTheRecord'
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
