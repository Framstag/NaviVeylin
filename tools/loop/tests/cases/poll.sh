#!/usr/bin/env bash
# The cases of group `poll`: the reader that answers which items' state moved since the previous reading
# (issue #1343, the reader half of #1175).
#
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the dispatch arms stay in
# `tools/loop/tests/loop-case-index.sh`.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this file, so a row
# here is a row of the suite and never a second declaration of it.

loop_shell_cases() {
  printf '%s\n' 'poll#aMovedItemIsNamedAndASteadyOneIsNot'
  printf '%s\n' 'poll#aReadAtItsLimitIsRefused'
}

case_poll_aMovedItemIsNamedAndASteadyOneIsNot() {
  # files: tools/loop/poll.sh tools/loop/lib.sh
  # Two readings of one fixture: the first takes the baseline and names everything in it, the second names exactly
  # the items whose state moved and leaves the steady ones alone. A label edit and a comment are the two moves a
  # person makes at 03:00, and both reach the reading through `updatedAt`.
  local d p f out reading
  p=$(new_project); d=$(scratch); f="$d/fixture"
  mkdir -p "$f" || fail "could not make the fixture directory"
  cat > "$f/issues.json" <<'JSON'
[{"number": 21, "state": "OPEN", "updatedAt": "2026-12-12T10:00:00Z",
  "labels": [{"name": "status/open"}, {"name": "agent/eligible"}]},
 {"number": 22, "state": "OPEN", "updatedAt": "2026-12-12T10:00:00Z",
  "labels": [{"name": "status/open"}]},
 {"number": 23, "state": "OPEN", "updatedAt": "2026-12-12T10:00:00Z",
  "labels": [{"name": "status/open"}]}]
JSON
  printf 'Framstag/NaviVeylin\n' > "$f/repo.txt" || fail "could not write the repository"
  export GH_STUB_DIR; GH_STUB_DIR="$f"
  mkdir -p "$p/.pi/issue-loop"
  reading="$p/.pi/issue-loop/poll-reading.json"

  # The first reading has no predecessor, so every item is new: the baseline is taken, and nothing is invented
  # about the items it carries.
  out=$(cd "$p" && bash "$LOOP_ENGINE/poll.sh" --reading "$reading" 2>&1) || fail "the first poll failed: $out"
  assert_eq "3" "$(printf '%s\n' "$out" | grep -c .)" "the first reading names every item as new"
  assert_contains "$out" "21	new" "an item with no predecessor is new"
  [ -f "$reading" ] || fail "the reading was not kept beside the state"

  # The tracker moves: #22 is edited (a comment moves `updatedAt`), #23 gets a label, #21 stands still.
  jq 'map(if .number == 22 then .updatedAt = "2026-12-13T03:00:00Z"
          elif .number == 23 then .labels += [{"name": "prio/p1"}]
          else . end)' "$f/issues.json" > "$f/issues.new"
  mv "$f/issues.new" "$f/issues.json"
  out=$(cd "$p" && bash "$LOOP_ENGINE/poll.sh" --reading "$reading" 2>&1) || fail "the second poll failed: $out"
  assert_contains "$out" "22	edited" "an item whose stamp moved is named"
  assert_contains "$out" "23	labels" "an item whose label set moved is named"
  assert_not_contains "$out" "21" "an item that stood still is not named"

  # A third reading over an unchanged tracker names nothing at all: the move is reported once, and a steady
  # tracker is the cheap answer this reader exists to give.
  out=$(cd "$p" && bash "$LOOP_ENGINE/poll.sh" --reading "$reading" 2>&1) || fail "the third poll failed: $out"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c .)" "a steady tracker names nothing"
}

case_poll_aReadAtItsLimitIsRefused() {
  # files: tools/loop/poll.sh tools/loop/lib.sh
  # A read that comes back as full as the window it asked for proves nothing about the items below it, so it is
  # refused and named — never reported as a shorter set that a scheduler rule would then act on (`issues_set_covered`,
  # the same rule `tools/issues/decisions.sh` applies to its own window).
  local d p f out status reading
  p=$(new_project); d=$(scratch); f="$d/fixture"
  mkdir -p "$f" || fail "could not make the fixture directory"
  # `issues_set_count` reads the tracker's own count; the stub answers it from the fixture, so one item is declared
  # and the listing is made to answer more than the window it was asked for.
  printf '%s\n' '[{"number": 21, "state": "OPEN", "updatedAt": "2026-12-12T10:00:00Z",
                  "labels": [{"name": "status/open"}]}]' > "$f/issues.json"
  printf 'Framstag/NaviVeylin\n' > "$f/repo.txt" || fail "could not write the repository"
  export GH_STUB_DIR; GH_STUB_DIR="$f"
  mkdir -p "$p/.pi/issue-loop"
  reading="$p/.pi/issue-loop/poll-reading.json"
  # A first read takes the baseline.
  (cd "$p" && bash "$LOOP_ENGINE/poll.sh" --reading "$reading" >/dev/null 2>&1) \
    || fail "the baseline reading failed"

  # The tracker now holds more than the window the poll asks for: the count is read first, and an answer that comes
  # back at the window's own size is the refusal the rule names.
  # The window is the caller's, as `decisions.sh` takes its own: a window of one over a tracker that answers one
  # item is a read that comes back as full as it asked, which is the state the rule refuses.
  out=$(cd "$p" && bash "$LOOP_ENGINE/poll.sh" --reading "$reading" --window 1 2>&1); status=$?
  assert_eq "3" "$status" "a read at its limit is refused rather than trusted: $out"
  assert_contains "$out" "issue-set-uncovered" "and the refusal is the rule's own word for a set it did not cover"
  assert_contains "$out" "came back full at 1" "and the refusal names the window it came back full on"
}
