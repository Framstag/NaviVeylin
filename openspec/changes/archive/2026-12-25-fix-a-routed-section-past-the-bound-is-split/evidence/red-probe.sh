#!/usr/bin/env bash
# red-probe.sh — the red case for splitting a routed section that is past the bound (issue #1608).
#
# Four cases, each a WHEN/THEN of openspec/specs/documentation-ownership/spec.md, "The routing cost is
# measured":
#
#   routed-read#bound      no section of guidelines/DesignCrossVariant.md is above the 12 000-byte bound
#   routed-read#route      every AGENTS.md row that routes a lettered sub-section of the document names
#                          §8c and states what it costs, in the kB form the row's figure is read in
#   routed-read#numbers    every citation still resolves — tools/check-doc-routes.sh exits 0 (the counter-case)
#   routed-read#verbatim   the split moved text instead of rewriting it: §8c carries the fault-isolation
#                          block verbatim from the base commit
#
# Usage: bash red-probe.sh [root] [base]
#   root  the tree to measure (default: the current directory)
#   base  the commit the moved block is read from (default: the run's base)
#
# stdout is JUnit XML; human lines go to stderr.
set -u

root=${1:-.}
root=$(cd "$root" && pwd)
base=${2:-0d3fbdfbb53572c5f1bc37f21e9d15d83b65e163}
doc=guidelines/DesignCrossVariant.md
docbase=${doc##*/}
bound=12000
first=151
last=212

tests=0
failures=0
cases=$(mktemp)
trap 'rm -f "$cases"' EXIT

record() { # name state message
  tests=$((tests + 1))
  local name=$1 state=$2 message=$3
  if [ "$state" = fail ]; then failures=$((failures + 1)); fi
  {
    printf '    <testcase name="%s" classname="routed-read">\n' "$name"
    [ "$state" = fail ] && printf '      <failure message="%s"/>\n' "$message"
    printf '    </testcase>\n'
  } >> "$cases"
  printf '%s %s — %s\n' "$([ "$state" = fail ] && printf FAIL || printf ok)" "$name" "$message" >&2
}

sizes=$(cd "$root" && ./tools/check-doc-routes.sh --sizes 2>/dev/null | sed -n 's/^check-doc-routes: section-cost //p')

# routed-read#bound
worst=$(printf '%s\n' "$sizes" | awk -v d="$docbase" '
  $1 == d { n = $2; sub(/^§/, "", n); if ($3 + 0 > m) { m = $3 + 0; w = n } }
  END { print w, m }')
worst_n=${worst% *}
worst_b=${worst#* }
if [ "${worst_b:-0}" -le "$bound" ]; then
  record 'routed-read#bound' ok "worst section §$worst_n is $worst_b bytes, at or below $bound"
else
  record 'routed-read#bound' fail "§$worst_n is $worst_b bytes, above the $bound-byte bound"
fi

# routed-read#route
rows=$(grep -F 'DesignCrossVariant.md' "$root/AGENTS.md" || true)
routed=$(printf '%s\n' "$rows" | grep -F '§8a' || true)
unpriced=$(printf '%s\n' "$routed" | grep -vF '§8c' | wc -l | tr -d ' ')
priced=$(printf '%s\n' "$rows" | grep -F '§8c' | grep -cE '[0-9]+(\.[0-9]+)? ?kB' || true)
if [ "$unpriced" = 0 ] && [ "${priced:-0}" -ge 1 ]; then
  record 'routed-read#route' ok "every row routing §8a also names §8c, and §8c's cost is stated"
else
  record 'routed-read#route' fail "$unpriced row(s) route §8a without naming §8c; $priced row(s) state §8c's cost"
fi

# routed-read#numbers
if (cd "$root" && ./tools/check-doc-routes.sh >/dev/null 2>&1); then
  record 'routed-read#numbers' ok 'every section reference resolves'
else
  record 'routed-read#numbers' fail 'tools/check-doc-routes.sh reported an unresolved reference'
fi

# routed-read#verbatim
base_block=$(git -C "$root" show "$base:$doc" | sed -n "${first},${last}p")
work_block=$(awk '/^## 8c\./{f=1;next} f&&/^## /{exit} f{print}' "$root/$doc" | sed '/^$/d')
if [ -n "$work_block" ] && [ "$base_block" = "$work_block" ]; then
  record 'routed-read#verbatim' ok "§8c carries the base commit's lines $first-$last verbatim"
else
  record 'routed-read#verbatim' fail "§8c does not carry the base commit's lines $first-$last verbatim"
fi

printf '<?xml version="1.0" encoding="UTF-8"?>\n'
printf '<testsuite name="routed-read" tests="%s" failures="%s">\n' "$tests" "$failures"
cat "$cases"
printf '</testsuite>\n'
