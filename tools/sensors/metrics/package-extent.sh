#!/usr/bin/env bash
# package-extent.sh — the package-extent row's measurement: how many files one declared structure row holds.
#
# The bound and the consecutive count are the registry row's and arrive in `SENSORS_THRESHOLD` and
# `SENSORS_CONSECUTIVE`: this script holds no threshold constant, so retuning the check is one edit in
# the row (design D9, D10). One declared row is one condition — the fingerprint is `(module, package)`, so an
# issue closes when that row drops under the bound, and a row that is split closes on the splitting commit.
#
# The unit and the scope are the recorded decision of the epic's design D2: *production files* per declared row,
# Kotlin and Java, non-recursive — a sub-package with a row of its own is counted in that row, and the share of
# the row's files that sit in a declared sub-directory is the cohesion row's business, not this one's. The test
# trees are out: `app/src/test/java` alone holds 344 files, a capability's tests outnumber its sources by
# design, and a bound that counted them would report the test suite's shape as a structural pathology. A row
# whose only directory is a test tree — a `shell` row for test support — carries no production extent, so it is
# skipped rather than measured at zero. The declaration the row reads is the caller's input, and where a module
# keeps its sources is the row's own field, so the script names no project path (design D12).
#
# The stderr half is the table: one `<files>\t<module>\t<package>` line per measured row, unsorted on stdout's
# contract and ranked here, so "which rows are largest" is answerable without the row filing anything.
#
# Inputs (set by `run.sh`): SENSORS_THRESHOLD, SENSORS_INPUT, SENSORS_ROW, SENSORS_CONDITIONS.
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"

threshold="${SENSORS_THRESHOLD:-0}"
tab=$(printf '\t')

declaration="${SENSORS_INPUT:-}"
if [ -z "$declaration" ] || [ ! -r "$declaration" ]; then
  # A declaration the check cannot read is the third outcome, never a clean one: an unreadable table would
  # otherwise reach the tracker as "no row is past the bound" (`backlog-sensors`, "The check itself failed").
  sensors_emit_error '{"module":"unknown","package":"unknown"}' "no-declaration"
  exit 0
fi

row_field() { # <name> → the row's own value, empty when the row does not carry the field
  [ -n "${SENSORS_ROW:-}" ] || return 0
  sensors_row_field "$SENSORS_ROW" "$1"
}

# Where this project keeps a module's sources: one entry per module, `module=path[+path]`, whitespace-free. The
# production roots only — the test roots are the scope note above, and a row that declared them would count a
# capability's tests as its extent. The list is the row's own (`tools/sensors/sensors.json`), never this engine's:
# a module's directory is a project value, and an engine that named one would stop being portable.
roots=$(row_field roots)
if [ -z "$roots" ]; then
  sensors_emit_error '{"module":"unknown","package":"unknown"}' "no-roots"
  exit 0
fi

root_of() { # <module> → the module's source roots, space-separated; empty when the row's roots miss the module
  local module="$1" pair
  for pair in $roots; do
    case "$pair" in
      "$module"=*) printf '%s' "${pair#*=}" | tr '+' ' '; return 0 ;;
    esac
  done
  return 0
}

imports_suffix() { # <package> → the path a package's directory has below its module's source root
  printf '%s' "${1//.//}"
}

sizes=""
while IFS="$tab" read -r module package _rest; do
  case "${module:-}" in ''|'#'*) continue ;; esac
  [ -n "${package:-}" ] || continue
  root=$(root_of "$module")
  [ -n "$root" ] || continue
  count=0
  found=0
  for r in $root; do
    dir="$SENSORS_ROOT/$r/$(imports_suffix "$package")"
    # A row whose directoris the tree does not hold is not a package: the declaration keeps a row until the
    # files move, and a row measured at a directory that is gone would report a number nobody can act on.
    [ -d "$dir" ] || continue
    found=1
    n=$(find "$dir" -maxdepth 1 -type f \( -name '*.kt' -o -name '*.java' \) 2>/dev/null | wc -l | tr -d ' ')
    count=$((count + ${n:-0}))
  done
  [ "$found" = 1 ] || continue
  # A declared directory holding no source is not a package either: nothing was moved into it, or the move took
  # every file and left the row behind — the check's own ratchet is what says so, and a zero here would read
  # as a healthy row.
  [ "$count" -gt 0 ] || continue
  sizes="$sizes$count$tab$module$tab$package"$'\n'
done < "$declaration"

# The ranked table, stderr only: the findings below are the contract, this is what a reader re-takes by hand.
ranked=$(printf '%s' "$sizes" | grep -v '^$' | sort -t "$tab" -k1,1nr)
printf '%s' "$ranked" >&2

findings=0

while IFS="$tab" read -r files module package; do
  [ -n "${package:-}" ] || continue
  sensors_compare "$files" "$threshold" greater-than || continue
  fields=$(jq -nc --arg module "$module" --arg package "$package" '{module: $module, package: $package}')
  fingerprint=$(sensors_fingerprint "$fields" "module package")
  sensors_emit "$fingerprint" "$files" violation "$fields" "" \
    "${module}: ${package} holds ${files} files" \
    "${package} holds ${files} files, past the row's bound of ${threshold} files for one declared package"
  findings=$((findings + 1))
done <<< "$ranked"

# Every condition this row owns and does not report as present has cleared — the fingerprint comes from the
# issue's own body record, so the clearing finding names the identity the issue carries (design D4).
while IFS= read -r fields; do
  [ -n "$fields" ] || continue
  fingerprint=$(sensors_fingerprint "$fields" "module package")
  module=$(jq -r '.module // empty' <<< "$fields")
  package=$(jq -r '.package // empty' <<< "$fields")
  current=$(printf '%s' "$ranked" | awk -F "$tab" -v m="$module" -v p="$package" '$2 == m && $3 == p { print $1; exit }')
  if [ -z "$current" ]; then
    # The recorded row is not in the measured tree at all — the declaration dropped it, or its directory went:
    # it carries no file count to report, and a number nobody measured is worse than none.
    sensors_emit "$fingerprint" "outside-scope" clear "$fields" "" \
      "the declared package is inside the size bound" \
      "${package} is not a declared package holding sources in the measured tree, so it carries no file count and no condition"
    findings=$((findings + 1))
    continue
  fi
  sensors_compare "$current" "$threshold" greater-than && continue
  sensors_emit "$fingerprint" "$current" clear "$fields" "" \
    "the declared package is inside the size bound" \
    "${package} holds ${current} files, inside the row's bound of ${threshold}"
  findings=$((findings + 1))
done < <(jq -c '.[]? | select(.state == "OPEN") | (.condition // {}) | select(length > 0)' <<< "${SENSORS_CONDITIONS:-[]}")

# A row that found nothing must say so: the runner reads a row that printed nothing as a failed check, and
# "no declared package is past the bound" is a verdict, not silence. The identity is the row's own, so the
# finding lands on no issue and closes nothing.
if [ "$findings" -eq 0 ]; then
  fields='{"module":"none","package":"none"}'
  fingerprint=$(sensors_fingerprint "$fields" "module package")
  sensors_emit "$fingerprint" "none" "clear" "$fields" "" \
    "no declared package is past the extent bound" \
    "every declared package holding sources is inside the row's bound of ${threshold} files, and no extent condition is recorded"
fi