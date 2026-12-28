#!/usr/bin/env bash
# red-probe.sh — the red case for splitting a routed section that is past the bound (issue #1607).
#
# Four cases, each a WHEN/THEN of openspec/specs/documentation-ownership/spec.md, "The routing cost is
# measured":
#
#   routed-read#bound      no section of guidelines/Backlog.md is above the 12 000-byte bound
#   routed-read#route      every AGENTS.md row that routes §5 also names §5a, §5b, §5c and §5d and states
#                          what each costs, in the kB form the row's figure is read in
#   routed-read#numbers    every citation still resolves — tools/check-doc-routes.sh exits 0 (the counter-case)
#   routed-read#verbatim   the split moved text instead of rewriting it: each lettered sub-section carries its
#                          base block verbatim from the base commit
#
# Usage: bash red-probe.sh [root] [base]
#   root  the tree to measure (default: the current directory)
#   base  the commit the moved blocks are read from (default: the run's base)
#
# stdout is JUnit XML; human lines go to stderr.
set -u

root=${1:-.}
root=$(cd "$root" && pwd)
base=${2:-08a26117a3a70e92d9c57bee72f216e49685fec3}
doc=guidelines/Backlog.md
docbase=${doc##*/}
bound=12000

tests=0
failures=0
cases=$(mktemp)
errfile=$(mktemp)
trap 'rm -f "$cases" "$errfile"' EXIT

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
rows=$(grep -F 'Backlog.md' "$root/AGENTS.md" || true)
routed=$(printf '%s\n' "$rows" | grep -F '§5' || true)
missing=""
for ref in 5a 5b 5c 5d; do
  printf '%s\n' "$routed" | grep -qF "§$ref" || missing="$missing §$ref"
done
priced=$(printf '%s\n' "$routed" | grep -oE '§5[a-d] [0-9]+(\.[0-9]+)? ?kB' | wc -l | tr -d ' ')
if [ -z "$missing" ] && [ "${priced:-0}" -ge 4 ]; then
  record 'routed-read#route' ok "every row routing §5 also names §5a, §5b, §5c and §5d, and each cost is stated"
else
  record 'routed-read#route' fail "row(s) routing §5 miss sub-section(s):$missing; $priced of 4 costs are stated"
fi

# routed-read#numbers
if (cd "$root" && ./tools/check-doc-routes.sh >"$errfile" 2>&1); then
  record 'routed-read#numbers' ok 'every section reference resolves'
else
  record 'routed-read#numbers' fail 'tools/check-doc-routes.sh reported an unresolved reference'
fi

# routed-read#verbatim
verbatim_fail=""
check_block() { # section first last
  local sec=$1 first=$2 last=$3 base_block work_block
  base_block=$(git -C "$root" show "$base:$doc" | sed -n "${first},${last}p" | sed '/^$/d')
  work_block=$(awk -v s="^## $sec\\." '$0 ~ s {f=1;next} f && /^## /{exit} f{print}' "$root/$doc" | sed '/^$/d')
  if [ -z "$work_block" ] || [ "$base_block" != "$work_block" ]; then
    verbatim_fail="$verbatim_fail §$sec(lines $first-$last)"
  fi
}
check_block 5a 230 306
check_block 5b 307 332
check_block 5c 334 380
check_block 5d 382 407
if [ -z "$verbatim_fail" ]; then
  record 'routed-read#verbatim' ok '§5a, §5b, §5c and §5d carry their base blocks verbatim'
else
  record 'routed-read#verbatim' fail "sub-section(s) do not carry their base block verbatim:$verbatim_fail"
fi

printf '<?xml version="1.0" encoding="UTF-8"?>\n'
printf '<testsuite name="routed-read" tests="%s" failures="%s">\n' "$tests" "$failures"
cat "$cases"
printf '</testsuite>\n'
