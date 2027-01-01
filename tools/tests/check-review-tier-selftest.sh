#!/usr/bin/env bash
# Self-test for tools/check-review-tier.sh: one case per assertion the review obligation owes.
#
# Two cases read this project's own table (`tools/review-tiers.tsv`) through the project's own profile, because the
# claim they make is about *this* tree's tiers: a documentation and tooling diff owes no reader, and a path under the
# run's engine owes one. The rest build a throwaway git tree under a temp directory — a table, a path→rules map and
# the files the rows name — so a table defect (a tier other than 0 or 1, a row with no reason, a row no tracked path
# reaches, a tier-1 row no route reaches, a table with no tier-1 row at all) is asserted without touching the
# repository's own files.
#
# Cases:
#   review-tier#aLowRiskPathSetNeedsNoReader         a docs/tooling diff with no reviewer round passes
#   review-tier#aHighRiskPathWithoutAReaderIsRefused  a tier-1 path with `--reviewed no` is refused, naming path and tier
#   review-tier#aHighRiskPathWithAReaderPasses        the same path with `--reviewed yes` passes
#   review-tier#aTablePasses                          a table whose tier-1 rows reach a route passes
#   review-tier#aTableWithNoTierOneRowIsRefused       a table declaring no tier-1 row is refused
#   review-tier#aTierOneRowNoRouteReachesIsRefused    a tier-1 row no route of the map reaches is refused
#   review-tier#aRowNoTrackedPathMatchesIsRefused     a row whose glob reaches no tracked path is refused
#
# Usage: bash tools/tests/check-review-tier-selftest.sh [--list] [--case <group#name>]
# Exit:  0 every named case passed, 1 a case failed, 2 usage or an unusable tree.
set -uo pipefail

root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
check="$root/tools/check-review-tier.sh"
[ -x "$check" ] || { printf 'check-review-tier-selftest: %s is not executable\n' "$check" >&2; exit 2; }

all_cases=(
  review-tier#aLowRiskPathSetNeedsNoReader
  review-tier#aHighRiskPathWithoutAReaderIsRefused
  review-tier#aHighRiskPathWithAReaderPasses
  review-tier#aTablePasses
  review-tier#aTableWithNoTierOneRowIsRefused
  review-tier#aTierOneRowNoRouteReachesIsRefused
  review-tier#aRowNoTrackedPathMatchesIsRefused
)

list_only=0
only_case=""
while [ $# -gt 0 ]; do
  case "$1" in
    --list) list_only=1; shift ;;
    --case) [ $# -ge 2 ] || { printf 'check-review-tier-selftest: --case needs a value\n' >&2; exit 2; }
            only_case="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,24p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) printf 'check-review-tier-selftest: unknown argument %s\n' "$1" >&2; exit 2 ;;
  esac
done

if [ "$list_only" -eq 1 ]; then printf '%s\n' "${all_cases[@]}"; exit 0; fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/review-tier-selftest.XXXXXX") || exit 2
trap 'rm -rf "$tmp"' EXIT

pass=0
failed=0

# fixture <dir> — a throwaway git tree the table pass reads: the profile, the path→rules map and one tracked file
# per family a row names. `git add` is all `git ls-files` needs; nothing is committed anywhere.
fixture() { # <dir>
  local dir="$1"
  mkdir -p "$dir/tools" "$dir/src" "$dir/docs"
  printf '{"reviewTiers":"tools/tiers.tsv","docRoutes":"tools/routes.json"}\n' > "$dir/tools/tooling.json"
  printf '{"routes":[{"glob":"src/**","sections":["Design.md §1"],"rules":[]}]}\n' > "$dir/tools/routes.json"
  printf 'fun main() {}\n' > "$dir/src/Main.kt"
  printf '# docs\n' > "$dir/docs/readme.md"
  printf '#!/usr/bin/env bash\n' > "$dir/tools/x.sh"
  : > "$dir/tools/tiers.tsv"
  git -C "$dir" init -q && git -C "$dir" add -A
}

tier_row() { # <file> <tier> <glob> <why>
  printf '%s\t%s\t%s\n' "$2" "$3" "$4" >> "$1"
}

expect() { # <case> <want-exit> <needle|-> <args…>
  local name="$1" want="$2" needle="$3"
  shift 3
  local out got ok=1
  out=$("$check" "$@" 2>&1)
  got=$?
  [ "$got" = "$want" ] || ok=0
  if [ "$needle" != "-" ] && ! printf '%s\n' "$out" | grep -Fq -- "$needle"; then ok=0; fi
  if [ "$ok" = 1 ]; then
    pass=$((pass + 1))
    printf 'ok    %s\n' "$name"
  else
    failed=$((failed + 1))
    printf 'FAIL  %s — exit %s (wanted %s), needle %s\n%s\n' "$name" "$got" "$want" "$needle" "$out"
  fi
}

run_case() { # <name>
  local name="$1" dir
  case "$name" in
    review-tier#aLowRiskPathSetNeedsNoReader)
      printf 'docs/2026-01-01-note.md\nguidelines/Build.md\nopenspec/changes/x/spec.md\ntools/check-sonar-workflow.sh\n' \
        > "$tmp/low.paths"
      expect "$name" 0 'tier=0 paths=4 reviewed=no' --root "$root" --paths "$tmp/low.paths" --reviewed no
      ;;
    review-tier#aHighRiskPathWithoutAReaderIsRefused)
      printf 'tools/loop/lib.sh\n' > "$tmp/high.paths"
      expect "$name" 1 'path=tools/loop/lib.sh tier=1' --root "$root" --paths "$tmp/high.paths" --reviewed no
      ;;
    review-tier#aHighRiskPathWithAReaderPasses)
      printf 'tools/loop/lib.sh\n' > "$tmp/high2.paths"
      expect "$name" 0 'tier=1 paths=1 reviewed=yes' --root "$root" --paths "$tmp/high2.paths" --reviewed yes
      ;;
    review-tier#aTablePasses)
      dir="$tmp/passes"
      fixture "$dir"
      tier_row "$dir/tools/tiers.tsv" 0 'docs/**' 'prose, corrected by the next change that reads it'
      tier_row "$dir/tools/tiers.tsv" 1 'src/**' 'the compiled tree every behaviour lands in'
      expect "$name" 0 'table: rows=2 tier0=1 tier1=1' --root "$dir"
      ;;
    review-tier#aTableWithNoTierOneRowIsRefused)
      dir="$tmp/no-tier-one"
      fixture "$dir"
      tier_row "$dir/tools/tiers.tsv" 0 'docs/**' 'prose, corrected by the next change that reads it'
      tier_row "$dir/tools/tiers.tsv" 0 'src/**' 'the compiled tree every behaviour lands in'
      expect "$name" 1 'no tier-1 row' --root "$dir"
      ;;
    review-tier#aTierOneRowNoRouteReachesIsRefused)
      dir="$tmp/no-route"
      fixture "$dir"
      tier_row "$dir/tools/tiers.tsv" 0 'tools/**' 'the tooling, reddened by its own self-test'
      tier_row "$dir/tools/tiers.tsv" 1 'docs/**' 'a document a reader is owed for'
      expect "$name" 1 'no route of' --root "$dir"
      ;;
    review-tier#aRowNoTrackedPathMatchesIsRefused)
      dir="$tmp/no-hit"
      fixture "$dir"
      tier_row "$dir/tools/tiers.tsv" 0 'nowhere/**' 'a family no tracked path carries'
      tier_row "$dir/tools/tiers.tsv" 1 'src/**' 'the compiled tree every behaviour lands in'
      expect "$name" 1 'no tracked path matches' --root "$dir"
      ;;
    *) printf 'check-review-tier-selftest: unknown case %s\n' "$name" >&2; exit 2 ;;
  esac
}

if [ -n "$only_case" ]; then
  run_case "$only_case"
else
  for c in "${all_cases[@]}"; do run_case "$c"; done
fi

printf 'review-tier: %s passed, %s failed\n' "$pass" "$failed"
[ "$failed" -eq 0 ] || exit 1
exit 0
