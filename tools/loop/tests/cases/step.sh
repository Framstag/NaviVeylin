#!/usr/bin/env bash
# The cases of group `step`, the step process's own (issue #1169): the record a later entry takes its input from, and
# the one reader beside it. The block arms reach it through `step_classify`, which fills it from the fields a site gives
# (`#1317`), so what the case below holds is the record's equality with the values the entry holds today.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'step#theInputRecordCarriesWhatTheArmsRead'
  printf '%s\n' 'step#uncommittedAndRefusedAreFunctionsOfTheRecord'
}

case_step_uncommittedAndRefusedAreFunctionsOfTheRecord() {
  # files: tools/loop/evidence.sh
  # Issue #1318 (#1169's third child): the two classes that carry three sites each, in the shape `class_outside_write`
  # set — one function per class, every fact through `step_input_field`, the verdict printed, no global written.
  local dir probe out code
  dir=$(scratch)
  probe="$dir/classes.sh"
  cat > "$probe" <<'PROBE'
set -uo pipefail
# `evidence.sh` sources the engine's own library through `$here`, so the probe sets it the way an entry would: the
# library is the file's own neighbour, and the case hands it the engine directory `evidence.sh` lives in — the
# path is stripped of its file name, because `<file>/..` names no directory a shell can open.
here="${1%/*}"
# shellcheck source=tools/loop/evidence.sh
. "$1"
step_input_read "$2" "$3" "$4" 2 1 "$5" "$6" "$7" "$8" "$9" "${10}" "${11}" "${12}" "${13}" "${14}" "${15}" "${16}" "${17}"
outcome="untouched"; stop_reason="untouched"; blocked_reason="untouched"
for site in commit-refused tree-at-base no-archived-change; do
  printf 'uncommitted %s -> %s\n' "$site" "$(class_uncommitted "$site" | paste -sd'|' -)"
done
for site in pre-gate last-round gate-closed; do
  printf 'refused %s -> %s\n' "$site" "$(class_refused "$site" | paste -sd'|' -)"
done
printf 'globals %s/%s/%s\n' "$outcome" "$stop_reason" "$blocked_reason"
PROBE
  out=$( bash "$probe" "$LOOP_ENGINE/evidence.sh" report.md tally ' M x' worker 'the tree changed' '' \
    17 'pre-commit said no' 'a1b2c3d4' ' (attributed: the child)' 1 'the gate refused it' 'named nothing' 3 2 refused ) ; code=$?
  assert_eq 0 "$code" "the two classes answer every site they own: $out"
  assert_contains "$out" "uncommitted commit-refused -> uncommitted|end-item's commit was refused (status 17): pre-commit said no — the tree stands uncommitted at HEAD a1b2c3d4" \
    "the refused commit's reason is the arm's own, verbatim"
  assert_contains "$out" "uncommitted tree-at-base -> uncommitted|reported success but the tree is still at the base commit — nothing was committed (attributed: the child)" \
    "the base-commit reason carries the outside-write clause the arm appends"
  assert_contains "$out" "uncommitted no-archived-change -> uncommitted|reported success but no archived change appears in the run's diff" \
    "and the third has no clause at all, which is the arm's shape too"
  assert_contains "$out" "refused pre-gate -> refused|the gate refused it" "the pre-gate refusal is the arm's own string"
  assert_contains "$out" "refused last-round -> refused|named nothing" "a named refusal stands in for the round's sentence"
  assert_contains "$out" "refused gate-closed -> refused|the gate did not pass (refused) and the close records no waiver — LOOP-GATE-WAIVED is the one clause that stands in its place, and a tally the child recorded no waiver for is refused rather than defaulted" \
    "and the gate's own field is what the close site reads"
  assert_contains "$out" "globals untouched/untouched/untouched" \
    "no class writes a global: the three the arms used to set are exactly as they were before the call"
}
case_step_theInputRecordCarriesWhatTheArmsRead() {
  # files: tools/loop/evidence.sh
  local dir probe out code
  dir=$(scratch)
  mkdir -p "$dir/tally"
  probe="$dir/step-input.sh"
  # The entry's own locals, as the entry holds them today: the child's report (`run.sh:1274`), the gate's tally
  # directory (`run.sh:1734`), the tree reading (`evidence.sh:278`) and the two retry counters (`run.sh:952`,
  # `run.sh:961`). The probe is a script of its own so the record is filled in a shell the case did not already
  # dirty, which is how a reader would take it.
  cat > "$probe" <<'PROBE'
#!/usr/bin/env bash
set -uo pipefail
here="$LOOP_ENGINE"
source "$here/evidence.sh"
final_report="$1"
gate_tally_dir="$2"
tree_reading="$3"
retry_spent_child_start="$4"
retry_spent_answer_empty="$5"
step_input_read "$final_report" "$gate_tally_dir" "$tree_reading" "$retry_spent_child_start" "$retry_spent_answer_empty"
for field in report tally tree retries_child_start retries_answer_empty; do
  printf 'field %s=%s\n' "$field" "$(step_input_field "$field")"
done
printf 'field unknown=%s\n' "$(step_input_field no_such_field)"
# A source that carries nothing: the report the run holds when no child wrote one, the tally before a gate ran, the
# tree reading of a clean tree and both counters at their start.
step_input_read "" "" "" "" ""
for field in report tally tree retries_child_start retries_answer_empty; do
  printf 'empty %s=%s\n' "$field" "$(step_input_field "$field")"
done
PROBE

  out=$( bash "$probe" "$dir/worker-gate.md" "$dir/tally" ' M tools/loop/evidence.sh' 2 1 ); code=$?
  assert_eq 0 "$code" "the record is filled from the four sources the entry holds: $out"
  assert_contains "$out" "field report=$dir/worker-gate.md" "the report field is the child report path the entry holds"
  assert_contains "$out" "field tally=$dir/tally" "the tally field is the gate's tally directory the entry holds"
  assert_contains "$out" "field tree= M tools/loop/evidence.sh" "the tree field is the reading the entry holds, spaces and all"
  assert_contains "$out" "field retries_child_start=2" "the first retry counter is the entry's own"
  assert_contains "$out" "field retries_answer_empty=1" "and the second one beside it"
  assert_contains "$out" "field unknown=null" "a field the record does not carry is null"

  assert_eq 5 "$(printf '%s\n' "$out" | grep -c '^empty [a-z_]*=null$' || true)" \
    "every source that carries nothing leaves a null field: $(printf '%s\n' "$out" | grep '^empty ' | tr '\n' ' ')"
  assert_eq 0 "$(printf '%s\n' "$out" | grep -cE '^(empty|field) [a-z_]*=$' || true)" \
    "and no field is an empty string, which no arm could tell from a source that answered nothing"
}
