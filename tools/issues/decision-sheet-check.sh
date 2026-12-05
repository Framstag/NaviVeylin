#!/usr/bin/env bash
# Check a decision sheet's score block against the sheet's own columns.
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
# Usage: decision-sheet-check.sh <sheet>|-     (a file, or - for stdin)
# Prints one `row: <option> points=<n> outcome=<o>` line per row, then `scores: valid rows=<n>`.
# Exit: 0 the sheet agrees with itself (or carries no block), 2 usage or an unreadable sheet,
#       3 the sheet contradicts itself — its escalation lines name each row and the bracket it broke.
set -uo pipefail

sheet="${1:-}"
case "$sheet" in
  ''|-h|--help) sed -n '23,27p' "$0"; exit 2 ;;
esac
if [ "$sheet" = '-' ]; then
  input=/dev/stdin
else
  [ -r "$sheet" ] || { printf 'decision-sheet-check: no readable sheet: %s\n' "$sheet" >&2; exit 2; }
  input="$sheet"
fi

# One pass over the sheet. The marker opens the block and only what follows it is read, so a table elsewhere in the
# sheet is not mistaken for the score; the first row after the marker is the header and the second the separator.
awk '
function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
BEGIN { marker = "<!-- decision-scores -->"; inblock = 0; header = 0; rows = 0; bad = 0 }
{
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
  rows++
}
END {
  if (!inblock) { print "scores: absent — the sheet answers as it stands"; exit 0 }
  if (bad > 0) { printf "scores: invalid rows=%d\n", bad; exit 3 }
  if (rows == 0) { print "escalates: the score block carries no row"; exit 3 }
  printf "scores: valid rows=%d\n", rows
  exit 0
}' "$input"
