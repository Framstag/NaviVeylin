#!/usr/bin/env bash
# The loop's `land#` cases: what the run's record says about a landing the remote's base branch does not carry
# (issue #1441). Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; its rows are declared here
# and its arms live in `tools/loop/tests/loop-case-index.sh`.
loop_shell_cases() {
  printf '%s\n' 'land#anUnpublishedLandingIsNamed'
}

# A landing commit the remote's base branch does not carry is named as unpublished in the report, beside the closure
# it produced, and the count of unpublished landings excludes one the remote does carry.
case_land_anUnpublishedLandingIsNamed() {
  # files: tools/loop/lib.sh tools/loop/report.sh tools/loop/state.sh tools/pi-child-events.sh tools/tooling.json
  local p out line published unpublished
  p=$(new_project)
  init_state "$p" 2 90
  printf '[{"issue":21,"class":"bug","verdict":"eligible","rank":1},{"issue":22,"class":"bug","verdict":"eligible","rank":2}]' |
    run_state "$p" queue >/dev/null
  printf 'published\n' > "$p/published.txt"
  git -C "$p" add published.txt
  git -C "$p" commit -qm 'fix: a-published-landing (#900)'
  published=$(git -C "$p" rev-parse HEAD)
  git -C "$p" push -q origin main || fail "could not publish the first landing"
  printf 'unpublished\n' > "$p/unpublished.txt"
  git -C "$p" add unpublished.txt
  git -C "$p" commit -qm 'fix: an-unpublished-landing (#959)'
  unpublished=$(git -C "$p" rev-parse HEAD)
  run_state "$p" done 21 --result done --verdict closed --change fix-published --wall 10 \
    --merged-branch fix/issue-21-a --merged-commits 1111111 --merged-sha "$published" \
    --merged-evidence "the change's own tasks" --adopted yes >/dev/null ||
    fail "the published landing was refused"
  run_state "$p" done 22 --result done --verdict closed --change fix-unpublished --wall 11 \
    --merged-branch fix/issue-22-b --merged-commits 2222222 --merged-sha "$unpublished" \
    --merged-evidence "the change's own tasks" --adopted yes >/dev/null ||
    fail "the unpublished landing was refused"
  out=$(run_report "$p") || fail "the report failed"
  line=$(printf '%s\n' "$out" | grep -m1 '^merged finished attempts: ' || true)
  [ -n "$line" ] || fail "no merged finished attempts line in the report"
  assert_contains "$line" "#21 fix/issue-21-a · commits 1111111 · evidence the change's own tasks" \
    "the landing the remote carries is listed without the unpublished marker"
  assert_contains "$line" "#22 fix/issue-22-b · commits 2222222 · evidence the change's own tasks · unpublished" \
    "the landing the remote does not carry is named unpublished beside its closure"
  assert_not_contains "$line" "#21 fix/issue-21-a · commits 1111111 · evidence the change's own tasks · unpublished" \
    "the published landing is not counted unpublished"
  assert_contains "$line" "of which unpublished: 1" "and the line carries the count of unpublished landings"
  line=$(printf '%s\n' "$(run_state "$p" report)" | grep -m1 '^merged finished attempts: ' || true)
  assert_contains "$line" "of which unpublished: 1" "the state's own report names it the same way"
  return 0
}
