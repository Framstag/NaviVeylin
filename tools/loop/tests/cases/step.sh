#!/usr/bin/env bash
# The cases of group `step`, the step process's own (issue #1169): the record a later entry takes its input from, and
# the one reader beside it. No arm of the run reads it yet — the block arms keep their own reads until #1169-c — so
# what the case below holds is the record's equality with the values the entry holds today.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'step#theInputRecordCarriesWhatTheArmsRead'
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
