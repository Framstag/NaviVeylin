#!/usr/bin/env bash
# sonar-maintainability-probe.sh — the maintainability row's reading for item #1204's rule
# (`kotlin:S1192`), with the findings record derived from the tree instead of from the analysis: one issue
# per double-quoted literal a file carries three or more times, which is the shape the rule files. The
# reading is then taken by the row's own script (`tools/sensors/metrics/sonar-maintainability.sh`) through
# the `SENSORS_INPUT` record it already accepts, so the number printed is the sensor's, not this probe's.
#
# The tree inspected and the tree holding the sensor are two: the red reading is taken over a copy of the
# file as the base commit carries it (a tree with the sensor in it would be a second checkout), so the
# sensor is resolved from the invoking directory, where `tools/sensors/metrics/` lives.
#
# Usage: sonar-maintainability-probe.sh [<tree holding app/src/main/.../MapCanvasViewModelPoi.kt>]
set -uo pipefail
TREE="${1:-.}"
PATH_TO_FILE="app/src/main/java/com/naviveylin/platform/map/MapCanvasViewModelPoi.kt"
FINGERPRINT="57b4995730ae34f7571226b33f5fda7c185ac764125d9f38cd14a2c29079620b"
RULE="kotlin:S1192"

[ -f "$TREE/$PATH_TO_FILE" ] || { echo "no $PATH_TO_FILE under $TREE" >&2; exit 2; }

sensor=""
d=$(pwd)
while [ "$d" != "/" ]; do
  if [ -f "$d/tools/sensors/metrics/sonar-maintainability.sh" ]; then sensor="$d/tools/sensors/metrics/sonar-maintainability.sh"; break; fi
  d=$(dirname "$d")
done
[ -n "$sensor" ] || { echo "no tools/sensors/metrics/sonar-maintainability.sh above $(pwd)" >&2; exit 2; }

# The rule's own definition over the file: every literal it carries three times or more. A literal count of
# 0 is a findings record with no issue, which is the record a clear analysis publishes.
issues=$(grep -o '"[^"]*"' "$TREE/$PATH_TO_FILE" | sort | uniq -c |
  grep -E '^ *[3-9] |^ *[1-9][0-9]+ ' |
  jq -R -s -c --arg p "$PATH_TO_FILE" --arg rule "$RULE" '
    split("\n")
    | map(select(length > 0))
    | map(capture("^ *(?<n>[0-9]+) (?<literal>.*)$"))
    | map({rule: $rule, path: $p, quality: "MAINTAINABILITY", severity: "HIGH",
           occurrences: (.n | tonumber),
           message: "define a constant instead of duplicating this literal \(.literal)"})')
[ -n "$issues" ] || issues='[]'

record=$(jq -nc --argjson issues "$issues" '{issues: $issues}')
conditions=$(jq -nc --arg rule "$RULE" --arg f "$FINGERPRINT" \
  '[{state: "OPEN", fingerprint: $f, condition: {rule: $rule}}]')
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
printf '%s\n' "$record" > "$tmp"

echo "# sonar-maintainability probe — $TREE/$PATH_TO_FILE"
echo "# rule=$RULE floor=HIGH; findings derived from the tree (a literal repeated 3+ times)"
echo "# literal occurrences in the file:"
grep -o '"[^"]*"' "$TREE/$PATH_TO_FILE" | sort | uniq -c | grep -E '^ *[3-9] |^ *[1-9][0-9]+ ' | sed 's/^ */#   /' || echo "#   (none)"
SENSORS_INPUT="$tmp" SENSORS_CONDITIONS="$conditions" bash "$sensor" 2>/dev/null
echo "# taken $(date -u +%Y-%m-%dT%H:%M:%SZ) at $(git rev-parse --short HEAD 2>/dev/null || echo -), $(git status --porcelain 2>/dev/null | wc -l) changed path(s) in the invoking tree"
