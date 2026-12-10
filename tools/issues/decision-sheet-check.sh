#!/usr/bin/env bash
# Check a decision sheet's score block against the sheet's own columns, and say whether the rule answers it.
#
# A sheet grades its options on one integer 0-10, and that number is not a second judgement: it is read off the
# columns the sheet already states — whether the option closes the observation, at what residue, and at what risk.
# The block a caller parses is therefore the last thing the sheet carries, marked by `<!-- decision-scores -->` and
# one row per option: the option, its points, the outcome it implies and the clause the number rests on.
#
# Four outcomes, each with the bracket of points it implies. A number outside its own bracket is a sheet that
# contradicts itself, and this verb escalates it rather than answering the item: the item a person answers is the
# one the sheet agrees with.
#
#   full       8-10   closes the observation in full: 10 with nothing owed and a Low risk, 8-9 with one of a named
#                    residue or a Medium risk
#   recounts   6-7    closes it, but the cause is re-counted — the symptom moves rather than ends — or it buys work
#                    that is undone later
#   partial    4-5    a residue the item still owes and the cause survives
#   no         0-3    the observation stays, the option buys the symptom, or its risk is unowned
#
# The block is **optional**: a sheet that carries none is a sheet a person answers exactly as it stands, which is
# what keeps the answer path running when the block is not written yet. This verb is a check of what a sheet says
# about itself, never a gate on whether the owner may answer.
#
# The rule (issue #1180): the arithmetic the block carries is applied here rather than by eye, and a sheet whose
# winner clears it is answered without a person. The numbers are the profile's own, under
# `decisionScores.autoAnswer` — the points a winner must carry, the margin it must hold over the runner-up, and the
# floor a runner-up must reach before its margin counts at all, which is the rubric's own `partial` floor and what
# stops a padded weak row from buying a margin. The transition the rule performs is the one the sheet's own
# `<!-- recommend: <outcome> -->` line names, and it fires only when that outcome is one of the `outcomes` the
# profile enables — a first enablement at `park` and `retire`, because those two move the fewest things, with
# `continue` following once the shadow record shows no disagreement in that class and `device` never, since it
# needs hardware. A profile carrying no such section declares that no sheet is answered by the rule, and a sheet
# that records no recommendation is answered as it stands: the rule's line is a verdict about the sheet, never a
# refusal of it, so it changes no exit code. The row the rule reads as the winner is the row the sheet's own
# `**Recommendation: <option>**` line names — a transition read off one row while the sheet recommends another is
# not that sheet's reading, so it is named and left to the person.
#
# Usage: decision-sheet-check.sh <sheet>|- [--profile <path>]
# Prints one `row: <option> points=<n> outcome=<o>` line per row, then `scores: valid rows=<n>`, then one
# `auto-answer: fires — …` or `auto-answer: none — <clause>` line.
# Exit: 0 the sheet agrees with itself (or carries no block) — the rule's verdict is its last line, not its code,
#       2 usage or an unreadable sheet,
#       3 the sheet contradicts itself — its escalation lines name each row and the bracket it broke.
set -uo pipefail

sheet=""
profile="${ISSUES_PROFILE:-}"
while [ $# -gt 0 ]; do
  case "$1" in
    --profile)
      [ $# -ge 2 ] || { printf 'decision-sheet-check: --profile needs a path\n' >&2; exit 2; }
      profile="${2:-}"; shift 2 ;;
    --*) printf 'decision-sheet-check: unknown argument %s\n' "$1" >&2; exit 2 ;;
    *) [ -z "$sheet" ] || { printf 'decision-sheet-check: sheet given twice\n' >&2; exit 2; }; sheet="$1"; shift ;;
  esac
done
case "$sheet" in
  '') sed -n '26,36p' "$0"; exit 2 ;;
  -h|--help) sed -n '2,36p' "$0"; exit 2 ;;
esac
if [ "$sheet" = '-' ]; then
  input=/dev/stdin
else
  [ -r "$sheet" ] || { printf 'decision-sheet-check: no readable sheet: %s\n' "$sheet" >&2; exit 2; }
  input="$sheet"
fi

# The profile's numbers, when it declares them (issue #1180). A project that carries no section, or a caller with no
# readable profile, declares that no sheet is answered by the rule — and the line says which, so a reader does not
# read "fired nothing" as "the sheets were all too close".
if [ -n "${profile:-}" ] && [ -r "$profile" ]; then
  :
else
  profile=""
  root=$(git rev-parse --show-toplevel 2>/dev/null || true)
  if [ -n "$root" ] && [ -r "$root/tools/tooling.json" ]; then profile="$root/tools/tooling.json"; fi
fi
winner_floor=""; delta_floor=""; contender_floor=""; enabled=""
if [ -n "$profile" ] && command -v jq >/dev/null 2>&1; then
  winner_floor=$(jq -r '.decisionScores.autoAnswer.winner // empty' "$profile" 2>/dev/null || true)
  delta_floor=$(jq -r '.decisionScores.autoAnswer.delta // empty' "$profile" 2>/dev/null || true)
  contender_floor=$(jq -r '.decisionScores.autoAnswer.runnerUpFloor // empty' "$profile" 2>/dev/null || true)
  enabled=$(jq -r '(.decisionScores.autoAnswer.outcomes // []) | join(" ")' "$profile" 2>/dev/null || true)
fi

# One pass over the sheet. The marker opens the block and only what follows it is read, so a table elsewhere in the
# sheet is not mistaken for the score; the first row after the marker is the header and the second the separator.
awk -v winner_floor="$winner_floor" -v delta_floor="$delta_floor" -v contender_floor="$contender_floor" \
    -v enabled="$enabled" '
function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
function rule_clause(clause) { printf "auto-answer: none — %s\n", clause }
function rule() {
  best_token = best_option
  sub(/[ \t].*$/, "", best_token)
  if (winner_floor == "" || delta_floor == "" || contender_floor == "" || enabled == "") {
    rule_clause("the profile declares no decisionScores.autoAnswer, so no sheet is answered by the rule")
    return
  }
  if (recommend == "") {
    rule_clause("the sheet records no <!-- recommend: <outcome> --> line, so the rule has no transition to perform")
    return
  }
  if (rec_option == "") {
    rule_clause("the sheet names no **Recommendation: <option>** line, so the rule cannot tell that the row it reads as the winner is the row the sheet recommends")
    return
  }
  if (rec_option != best_token) {
    rule_clause("the sheet recommends " rec_option " and its winner is " best_token ", and a transition read off one row while the sheet names another is not the reading of the sheet")
    return
  }
  if (index(" " enabled " ", " " recommend " ") == 0) {
    rule_clause("the sheet recommends " recommend ", and the rule performs " enabled)
    return
  }
  if (best_points < winner_floor + 0) {
    rule_clause("the winner scores " best_points ", below the threshold " (winner_floor + 0))
    return
  }
  if (best_option != "" && second_option == "") {
    rule_clause("the sheet carries one row, so its winner holds no margin over a runner-up")
    return
  }
  if (second_points < contender_floor + 0) {
    rule_clause("the runner-up scores " second_points ", below the contender floor " (contender_floor + 0))
    return
  }
  if (best_points - second_points < delta_floor + 0) {
    rule_clause("the winner holds " (best_points - second_points) " over the runner-up, below the margin " (delta_floor + 0))
    return
  }
  printf "auto-answer: fires — %s outcome=%s points=%d runner-up=%d delta=%d (winner>=%d delta>=%d runner-up>=%d)\n", \
    best_option, recommend, best_points, second_points, best_points - second_points, \
    winner_floor + 0, delta_floor + 0, contender_floor + 0
}
BEGIN { marker = "<!-- decision-scores -->"; inblock = 0; header = 0; rows = 0; bad = 0
        recommend = ""; rec_option = ""; best_option = ""; best_token = ""
        second_option = ""; best_points = -1; second_points = -1 }
{
  if (trim($0) ~ /^<!-- recommend: /) {
    r = trim($0); sub(/^<!-- recommend: /, "", r); sub(/[ \t]*-->$/, "", r); recommend = r
  }
  if (trim($0) ~ /^\*\*Recommendation: /) {
    r = trim($0); sub(/^\*\*Recommendation: /, "", r); sub(/\*\*.*$/, "", r); r = trim(r)
    sub(/[ \t].*$/, "", r); rec_option = r
  }
  if (trim($0) == marker) { inblock = 1; header = 0; next }
  if (!inblock) next
  if ($0 !~ /^[ \t]*\|/) next
  count = split($0, cell, "|")
  fields = 0
  for (i = 2; i < count; i++) { fields++; f[fields] = trim(cell[i]) }
  if (header == 0) { header = 1; next }
  if (f[1] ~ /^:?-+:?$/) next
  if (fields < 4) { printf "escalates: %s carries %d column(s), and a row is option, points, outcome, anchor\n", f[1], fields; bad++; next }
  option = f[1]; points = f[2]; outcome = f[3]; anchor = f[4]
  if (outcome == "full")        { lo = 8; hi = 10 }
  else if (outcome == "recounts") { lo = 6; hi = 7 }
  else if (outcome == "partial")  { lo = 4; hi = 5 }
  else if (outcome == "no")       { lo = 0; hi = 3 }
  else {
    printf "escalates: %s names outcome \"%s\", which is not one of the four (full, recounts, partial, no)\n", option, outcome
    bad++; next
  }
  if (points !~ /^[0-9]+$/ || points + 0 > 10) {
    printf "escalates: %s carries \"%s\", which is not an integer from 0 to 10\n", option, points
    bad++; next
  }
  if (points + 0 < lo || points + 0 > hi) {
    printf "escalates: %s scores %s, outside %s'\''s bracket %d–%d\n", option, points, outcome, lo, hi
    bad++; next
  }
  if (anchor == "" || anchor == "-" || anchor == "—") {
    printf "escalates: %s scores %s with no anchor — a number with nothing behind it\n", option, points
    bad++; next
  }
  printf "row: %s points=%s outcome=%s\n", option, points, outcome
  if (points + 0 > best_points) {
    second_points = best_points; second_option = best_option
    best_points = points + 0; best_option = option
  } else if (points + 0 > second_points) {
    second_points = points + 0; second_option = option
  }
  rows++
}
END {
  if (!inblock) {
    print "scores: absent — the sheet answers as it stands"
    rule_clause("the sheet carries no score block, and the rule fires only where one does")
    exit 0
  }
  if (bad > 0) {
    printf "scores: invalid rows=%d\n", bad
    rule_clause("the score block contradicts itself, so the sheet is escalated rather than answered")
    exit 3
  }
  if (rows == 0) {
    print "escalates: the score block carries no row"
    rule_clause("the score block carries no row to read a winner off")
    exit 3
  }
  printf "scores: valid rows=%d\n", rows
  rule()
  exit 0
}' "$input"
