#!/usr/bin/env bash
# diff-coverage.sh — the diff-coverage row's measurement: the share of a merged change's own new lines that the
# coverage instrumentation reports as executed, per module (issue #1360).
#
# The `coverage` row applies its floor to a whole module, so a change that adds four hundred untested executable
# lines passes it, and "the new lines are proven" stays a reviewer's opinion instead of a number. This row
# attributes the coverage to the lines the diff added, so the floor is the change's, and it sits above the
# module's, because a change is expected to prove more of itself than a whole module does (design D9/D10 of
# `the-factory-measures-itself`; the bound is the row's, never this file's).
#
# It reads the Kover/JaCoCo XML reports the `coverage` row already consumes. The row declares which report
# belongs to which module (`reports`: module → XML), because the module is the fingerprint and the merged root
# report cannot say which module a line came from — a source path is only unique inside its report's package
# (design D12: the registry is data and this engine names no project value).
#
# A line is covered when the report executes all of its instructions (`mi="0"`; a line carrying any missed
# instruction is not covered); a line the diff added that the report does not carry at all is not counted,
# because the instrumentation measured nothing there — a docs-only hunk is no evidence either way and says so
# (`outside-scope`) instead of reading as proven.
#
# Inputs (set by `run.sh`): SENSORS_THRESHOLD, SENSORS_ROOT, SENSORS_ROW, SENSORS_INPUT, SENSORS_CONDITIONS.
#   SENSORS_INPUT      one XML report, or a directory of `<module>.xml` reports — overrides the row's `reports`
#   SENSORS_DIFF_BASE  the revision the merged diff is taken against (default `HEAD^`: the commit main received)
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"

bound="${SENSORS_THRESHOLD:-0}"
root="${SENSORS_ROOT:-$(cd "$here/../../.." && pwd)}"
input="${SENSORS_INPUT:-}"
base="${SENSORS_DIFF_BASE:-HEAD^}"

# The module a report of its own belongs to: its file name without the `.xml` suffix, so a fixture directory
# names its modules the way a project names them and no list has to be kept in step beside it.
module_of() {
  local name
  name=$(basename -- "$1")
  printf '%s' "${name%.xml}"
}

# The reports this run measures, one `module<TAB>path` per line: the caller's input when it named one, else the
# row's own declared list, resolved against the root (`run.sh` resolves only the single `input` field).
reports=""
if [ -n "$input" ]; then
  if [ -d "$input" ]; then
    for report in "$input"/*.xml; do
      [ -f "$report" ] || continue
      reports="$reports$(module_of "$report")	$report"$'\n'
    done
  elif [ -f "$input" ]; then
    reports="$(module_of "$input")	$input"$'\n'
  fi
else
  row_json="${SENSORS_ROW:-}"
  [ -n "$row_json" ] || row_json='{}'
  declared=$(jq -r '(.reports // [])[] | "\(.module)\t\(.xml)"' <<< "$row_json" 2>/dev/null || true)
  while IFS=$'\t' read -r module report; do
    [ -n "$module" ] && [ -n "$report" ] || continue
    case "$report" in /*) : ;; *) report="$root/$report" ;; esac
    reports="$reports$module	$report"$'\n'
  done <<< "$declared"
fi
if [ -z "$reports" ]; then
  sensors_emit_error '{"module":"unknown"}' "no-coverage-report"
  exit 0
fi

# The merged diff, as the added lines of the commit main received. A revision this checkout does not carry is
# reported as such: a row that cannot read its diff has not measured zero, and silence would read as a clear.
if ! diff_text=$(git -C "$root" diff --no-color --no-ext-diff --unified=0 "${base}...HEAD" 2>/dev/null); then
  sensors_emit_error '{"module":"unknown"}' "no-diff-base"
  exit 0
fi
added=$(printf '%s\n' "$diff_text" | awk '
  /^diff --git / { path = ""; next }
  /^\+\+\+ / { p = $2; sub(/^b\//, "", p); path = (p == "/dev/null" ? "" : p); next }
  /^@@ / { hunk = $3; sub(/^\+/, "", hunk); sub(/,.*/, "", hunk); line = hunk + 0; next }
  /^\+/ { if (path != "") printf "%s\t%d\n", path, line; line++ }
  ' 2>/dev/null)
if [ -z "$added" ]; then
  sensors_emit_error '{"module":"unknown"}' "no-diff-to-measure"
  exit 0
fi

while IFS=$'\t' read -r module report; do
  [ -n "$module" ] || continue
  if [ ! -f "$report" ]; then
    sensors_emit_error "$(jq -nc --arg m "$module" '{module: $m}')" "no-coverage-report"
    continue
  fi

  # The report's own line table, one `package/sourcefile<TAB>line<TAB>covered` row per measured line. The
  # generator's formatting is not assumed: JaCoCo writes the document on one line and Kover pretty-prints it, so
  # the tags are put on lines of their own first (the same reason `tools/build-inputs.sh` flattens its counter).
  lines=$(tr -d '\n' < "$report" |
    sed -e 's/<package/\n<package/g' -e 's/<sourcefile/\n<sourcefile/g' -e 's/<line/\n<line/g' |
    awk '
      function attr(s, k,   r) {
        if (match(s, k "=\"[^\"]*\"")) {
          r = substr(s, RSTART, RLENGTH)
          sub(/^[^"]*"/, "", r)
          sub(/"$/, "", r)
          return r
        }
        return ""
      }
      /<package / { pkg = attr($0, "name"); next }
      /<sourcefile / { sf = pkg "/" attr($0, "name"); next }
      /<line / {
        nr = attr($0, "nr"); missed = attr($0, "mi") + 0
        if (nr == "" || sf == "") next
        printf "%s\t%s\t%d\n", sf, nr, (missed > 0 ? 0 : 1)
      }')
  if [ -z "$lines" ]; then
    sensors_emit_error "$(jq -nc --arg m "$module" '{module: $m}')" "no-line-in-the-report"
    continue
  fi

  # The join: an added line counts when the report carries it, and the report's own path (`package/sourcefile`)
  # is matched as a suffix of the diff's path, so neither side has to declare a source root.
  result=$(
    { printf '%s\n' "$added" | sed 's/^/D\t/'
      printf '%s\n' "$lines" | sed 's/^/C\t/'
    } | awk -F'\t' '
      # The diff path ends with the report own `package/sourcefile` pair, so neither side declares a
      # source root. The comparison is literal: a report path may hold `.` or `+`, and it is a suffix.
      function ends_with(suffix, text,   tail) {
        if (text == suffix) return 1
        tail = "/" suffix
        return length(text) >= length(tail) && substr(text, length(text) - length(tail) + 1) == tail
      }
      $1 == "D" { path[++nd] = $2; want[nd] = $3; next }
      $1 == "C" {
        cov[$2 "\t" $3] = $4
        if (!($2 in seen)) { seen[$2] = 1; sf[++ns] = $2 }
        next
      }
      END {
        for (i = 1; i <= nd; i++) {
          hit = ""
          for (k = 1; k <= ns; k++) if (ends_with(sf[k], path[i])) { hit = sf[k]; break }
          if (hit == "") continue
          key = hit "\t" want[i]
          # A line the report does not carry was measured by nothing — an added comment or blank line — so
          # it is counted neither as covered nor as uncovered (the header rule: silence is no evidence).
          if (!(key in cov)) continue
          total++
          if (cov[key] == 1) covered++; else uncovered[path[i]]++
        }
        printf "%d\t%d\n", covered + 0, total + 0
        for (p in uncovered) printf "U\t%s\t%d\n", p, uncovered[p]
      }')
  covered=$(printf '%s\n' "$result" | awk -F'\t' '$1 != "U" { print $1; exit }')
  total=$(printf '%s\n' "$result" | awk -F'\t' '$1 != "U" { print $2; exit }')
  uncovered_paths=$(printf '%s\n' "$result" | awk -F'\t' '$1 == "U" { printf "%s%s (%d line(s))", sep, $2, $3; sep = ", " }' |
    cut -c1-400)

  fields=$(jq -nc --arg m "$module" '{module: $m}')
  fingerprint=$(sensors_fingerprint "$fields" "module")
  if [ "${total:-0}" -eq 0 ]; then
    printf 'diff-coverage: %s added no line the report measures (floor %s%%)\n' "$module" "$bound" >&2
    sensors_emit "$fingerprint" "outside-scope" clear "$fields" "" \
      "the new lines of $module are not measured" \
      "$module: the merged diff adds no line this report measures, so no share of new lines is claimed"
    continue
  fi
  percentage=$(awk -v c="$covered" -v t="$total" 'BEGIN { printf "%.1f", (t > 0 ? c * 100 / t : 0) }')
  printf 'diff-coverage: %s %s%% of %s new line(s) (floor %s%%)\n' \
    "$module" "$percentage" "$total" "$bound" >&2
  if sensors_compare "$percentage" "$bound" below-floor; then
    sensors_emit "$fingerprint" "$percentage" violation "$fields" "" \
      "the new lines of $module are below the floor" \
      "$module is at ${percentage}% of the ${total} line(s) the merged diff adds, below the ${bound}% floor — uncovered: ${uncovered_paths:-none named}"
  else
    sensors_emit "$fingerprint" "$percentage" clear "$fields" "" \
      "the new lines of $module are above the floor" \
      "$module is at ${percentage}% of the ${total} line(s) the merged diff adds, at or above the ${bound}% floor"
  fi
done <<< "$reports"
