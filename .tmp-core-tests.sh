#!/usr/bin/env bash
# .tmp-core-tests.sh — move the flat `:core` test tree into the six rows' packages.
#
# A test file's package is not its subject: the check reads it, so every test file must sit in a package the
# declaration holds. The subject is the row's own file when the test is named after one (`XTest.kt` → `X.kt`);
# otherwise the row of the class the test names most often. Nothing is guessed silently: a file with no match is
# printed and left where it is.
#
#   .tmp-core-tests.sh          report the plan
#   .tmp-core-tests.sh --apply  move, rewrite the package line, then leave the imports to `--repair`
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

MAIN=core/src/main/java/com/naviveylin/core
TEST=core/src/test/java/com/naviveylin/core
apply=0
[ "${1:-}" = "--apply" ] && apply=1

# class → row, from the row directories' file names (one public class per file in this tree) *and* from the
# top-level types a file declares — `VehicleAnchorPosition` lives inside `VehicleAnchor.kt`, and a test named
# after the type it exercises has to find it.
declare -A row_of
for dir in "$MAIN"/*/; do
  row=$(basename "$dir")
  for f in "$dir"*.kt; do
    [ -f "$f" ] || continue
    row_of["$(basename "$f" .kt)"]="$row"
    while read -r name; do
      [ -n "$name" ] && row_of["$name"]="$row"
    done < <(grep -oE '^(public |internal |abstract |open |sealed |data |value |enum |annotation |fun )*(class|interface|object|typealias) [A-Za-z_][A-Za-z0-9_]*' "$f" | sed -E 's/^.* //')
    # A test may be named after a top-level function or property instead (`DurationFormatTest` exercises
    # `formatDurationText`), so those names are in the map too.
    while read -r name; do
      [ -n "$name" ] && row_of["$name"]="$row"
    done < <(grep -oE '^(public |internal |inline |suspend |operator |const |expect |actual )*(fun|val|var) [A-Za-z_][A-Za-z0-9_]*' "$f" | sed -E 's/^.* //')
  done
done

# A guard that reads the module's own resource files is not named after a type: its row is the vocabulary that
# resolves those strings.
row_of[GermanTranslationCompleteness]=guidance

moved=0
left=0
for f in "$TEST"/*.kt; do
  [ -f "$f" ] || continue
  b=$(basename "$f" .kt)
  row=""
  subject=${b%Test}
  if [ -n "${row_of[$subject]:-}" ]; then
    row="${row_of[$subject]}"
    why="named after $subject.kt"
  else
    best=0
    for cls in "${!row_of[@]}"; do
      n=$(grep -oE "\b$cls\b" "$f" | wc -l | tr -d ' ')
      if [ "$n" -gt "$best" ]; then best=$n; row="${row_of[$cls]}"; why="$n references to $cls"; fi
    done
    [ "$best" -gt 0 ] || { echo "LEFT   $b — no moved class referenced"; left=$((left + 1)); continue; }
  fi
  echo "MOVE   $b -> $row ($why)"
  moved=$((moved + 1))
  [ "$apply" = 1 ] || continue
  mkdir -p "$TEST/$row"
  git mv "$f" "$TEST/$row/$b.kt" || { echo "move failed: $b" >&2; exit 1; }
  sed -i "s/^package com\.naviveylin\.core$/package com.naviveylin.core.$row/" "$TEST/$row/$b.kt"
done
echo "planned=$moved left=$left"
