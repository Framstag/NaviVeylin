#!/usr/bin/env bash
# package-cohesion.sh — the package-blob and package-flat rows' measurement: the share of a declared row's
# files that sit in its largest connected component.
#
# The bound, its direction and the consecutive count are the registry row's and arrive in `SENSORS_THRESHOLD`,
# `SENSORS_COMPARISON` and `SENSORS_CONSECUTIVE`; this script holds no threshold constant (design D9, D10). The
# two rows share this one script because they share the subject — the largest component's share of a row's
# files — and differ only in direction and in the floor: `package-blob` fires above 0.85 for a row of 20 files
# or more, `package-flat` fires below 0.60 for a row of 15 or more. The floor is a row field (`minFiles`) and is
# an *emission guard*, not a second comparison: the engine's vocabulary carries one comparison per row
# (`greater-than`, `below-floor`, `boolean`, `baseline-multiple`), so a row under the floor is silent rather
# than healthy, and the design states why a share of a three-file package says nothing (design D2).
#
# The graph is the row's own files and their same-package references: file A depends on file B when A's text
# carries B's declared top-level name — a Kotlin or Java type declared in either file, Kotlin's same-package
# visibility means a sibling's type is used by simple name, with no import to read. The unit is the file, not
# the class: a file carrying several classes is one node, which is the same cut the source-size row makes. The
# share, the file count and the largest component's member count are the three numbers the finding carries, so
# a reader can act on the row or on the component without re-running anything.
#
# The stderr half is the table: one `<share>\t<files>\t<members>\t<module>\t<package>` line per measured row,
# so "which rows are one component" is answerable without the row filing anything.
#
# Inputs (set by `run.sh`): SENSORS_THRESHOLD, SENSORS_COMPARISON, SENSORS_INPUT, SENSORS_ROW, SENSORS_CONDITIONS.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"

threshold="${SENSORS_THRESHOLD:-0}"
comparison="${SENSORS_COMPARISON:-greater-than}"
tab=$(printf '\t')

declaration="${SENSORS_INPUT:-}"
if [ -z "$declaration" ] || [ ! -r "$declaration" ]; then
  # A declaration the check cannot read is the third outcome, never a clean one: an unreadable table would
  # otherwise reach the tracker as "no row is one component" (`backlog-sensors`, "The check itself failed").
  sensors_emit_error '{"module":"unknown","package":"unknown"}' "no-declaration"
  exit 0
fi

row_field() { # <name> → the row's own value, empty when the row does not carry the field
  [ -n "${SENSORS_ROW:-}" ] || return 0
  sensors_row_field "$SENSORS_ROW" "$1"
}

# The production roots only, and why the test trees are out, are the extent row's scope note: a capability's
# tests outnumber its sources by design, and a share over them would measure the test suite's shape. The list is
# the row's own, for the reason the extent row states: a module's directory is a project value.
roots=$(row_field roots)
if [ -z "$roots" ]; then
  sensors_emit_error '{"module":"unknown","package":"unknown"}' "no-roots"
  exit 0
fi

root_of() { # <module> → the module's production source roots, space-separated
  local module="$1" pair
  for pair in $roots; do
    case "$pair" in
      "$module"=*) printf '%s' "${pair#*=}" | tr '+' ' '; return 0 ;;
    esac
  done
  return 0
}

# The floor below which a share says nothing: the row's own, defaulting to none so a row that declares no floor
# measures every row of its declaration.
floor=$(row_field minFiles)
case "$floor" in ''|*[!0-9]*) floor=0 ;; esac

# One row's largest component: <members>\t<files>, from the row's file list.
#
# The pass is one `awk`: it reads every file of the row once, records each file's declared top-level names, and
# then walks the recorded texts again — no per-pair shell call, which for a row of 85 files would be 7 000
# `grep`s and a minute per run.
read -r -d '' graph_awk <<'AWK'
  BEGIN {
    # A modifier or declaration keyword is never a declared type name: `data class Foo` names Foo, not `class`.
    split("public private protected internal data sealed abstract open final value annotation enum strictfp static class interface object record typealias", kw, " ")
    for (k in kw) keyword[kw[k]] = 1
  }
  FNR == 1 { count++; file[count] = FILENAME; current = count }
  # A declaration line's own name is the node label another file would use: Kotlin and Java both spell a
  # top-level type as keywords followed by the name, whatever modifiers precede them.
  {
    text[current] = text[current] $0 "\n"
    line = $0
    sub(/^[ \t]+/, "", line)
    if (line ~ /^(public |private |protected |internal |data |sealed |abstract |open |final |value |annotation |enum |strictfp |static )*(class|interface|object|enum|record|typealias)[ \t]+/) {
      n = split(line, words, /[ \t(<:{=]+/)
      for (i = 2; i <= n; i++) { if (words[i] ~ /^[A-Za-z_][A-Za-z0-9_]*$/ && !(words[i] in keyword)) { declared[words[i]] = current; break } }
    }
  }
  END {
    if (count == 0) { print "0\t0"; exit }
    for (i = 1; i <= count; i++) { parent[i] = i; size[i] = 1 }
    for (i = 1; i <= count; i++) {
      words_count = split(text[i], w, /[^A-Za-z0-9_]+/)
      for (j = 1; j <= words_count; j++) {
        other = declared[w[j]]
        if (other != "" && other != i) { a = find(i); b = find(other); if (a != b) { parent[a] = b; size[b] += size[a] } }
      }
    }
    largest = 0
    for (i = 1; i <= count; i++) { if (find(i) == i && size[i] > largest) largest = size[i] }
    print largest "\t" count
  }
  function find(x, r) { r = x; while (parent[r] != r) r = parent[r]; while (parent[x] != r) { next_x = parent[x]; parent[x] = r; x = next_x } return r }
AWK

measured=""
while IFS="$tab" read -r module package _rest; do
  case "${module:-}" in ''|'#'*) continue ;; esac
  [ -n "${package:-}" ] || continue
  root=$(root_of "$module")
  [ -n "$root" ] || continue
  files=""
  for r in $root; do
    dir="$SENSORS_ROOT/$r/${package//.//}"
    [ -d "$dir" ] || continue
    # NUL-separated, so a path with a space survives; the list is read back once below.
    while IFS= read -r -d '' f; do files="$files$f"$'\n'; done \
      < <(find "$dir" -maxdepth 1 -type f \( -name '*.kt' -o -name '*.java' \) -print0 2>/dev/null)
  done
  files=$(printf '%s' "$files" | grep -v '^$')
  [ -n "$files" ] || continue
  file_count=$(printf '%s\n' "$files" | wc -l | tr -d ' ')
  [ "$file_count" -ge "$floor" ] || continue
  # shellcheck disable=SC2046
  results=$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 -r awk "$graph_awk" 2>/dev/null)
  members=${results%%"$tab"*}
  files_seen=${results##*"$tab"}
  [ -n "$members" ] && [ "$members" -gt 0 ] || continue
  share=$(awk -v m="$members" -v f="$files_seen" 'BEGIN { printf "%.3f", m / f }')
  measured="$measured$share$tab$files_seen$tab$members$tab$module$tab$package"$'\n'
done < "$declaration"

ranked=$(printf '%s' "$measured" | grep -v '^$' | sort -t "$tab" -k1,1nr)
printf '%s' "$ranked" >&2

findings=0

while IFS="$tab" read -r share files_seen members module package; do
  [ -n "${package:-}" ] || continue
  sensors_compare "$share" "$threshold" "$comparison" || continue
  fields=$(jq -nc --arg module "$module" --arg package "$package" '{module: $module, package: $package}')
  fingerprint=$(sensors_fingerprint "$fields" "module package")
  sensors_emit "$fingerprint" "$share" violation "$fields" "" \
    "${module}: ${package} is ${share} one component (${members} of ${files_seen})" \
    "${members} of ${package}'s ${files_seen} files are one connected component, a share of ${share} where the row's bound is ${threshold} under ${comparison}"
  findings=$((findings + 1))
done <<< "$ranked"

# Every condition this row owns and does not report as present has cleared — the fingerprint comes from the
# issue's own body record, so the clearing finding names the identity the issue carries (design D4).
while IFS= read -r fields; do
  [ -n "$fields" ] || continue
  fingerprint=$(sensors_fingerprint "$fields" "module package")
  module=$(jq -r '.module // empty' <<< "$fields")
  package=$(jq -r '.package // empty' <<< "$fields")
  line=$(printf '%s' "$ranked" | awk -F "$tab" -v m="$module" -v p="$package" '$4 == m && $5 == p { print; exit }')
  if [ -z "$line" ]; then
    # The recorded row is below the floor or out of the measured tree: a share it does not have cannot be
    # reported, and a row under the floor carries no verdict from this row by design (design D2).
    sensors_emit "$fingerprint" "outside-scope" clear "$fields" "" \
      "the declared package is inside the cohesion bound" \
      "${package} carries no measured share in this run — it is below the row's file floor of ${floor} or not a declared package holding sources — so it carries no cohesion condition"
    findings=$((findings + 1))
    continue
  fi
  current=$(printf '%s' "$line" | cut -f1)
  sensors_compare "$current" "$threshold" "$comparison" && continue
  sensors_emit "$fingerprint" "$current" clear "$fields" "" \
    "the declared package is inside the cohesion bound" \
    "${package} is ${current} one component, inside the row's bound of ${threshold} under ${comparison}"
  findings=$((findings + 1))
done < <(jq -c '.[]? | select(.state == "OPEN") | (.condition // {}) | select(length > 0)' <<< "${SENSORS_CONDITIONS:-[]}")

# A row that found nothing must say so: the runner reads a row that printed nothing as a failed check, and
# "no declared package is one component" is a verdict, not silence. The identity is the row's own, so the
# finding lands on no issue and closes nothing.
if [ "$findings" -eq 0 ]; then
  fields='{"module":"none","package":"none"}'
  fingerprint=$(sensors_fingerprint "$fields" "module package")
  sensors_emit "$fingerprint" "none" "clear" "$fields" "" \
    "no declared package is past the cohesion bound" \
    "every measured package row sits inside the bound of ${threshold} under ${comparison}, and no cohesion condition is recorded"
fi