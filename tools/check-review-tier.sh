#!/usr/bin/env bash
# check-review-tier.sh — a diff's review obligation follows the paths it touches, not its size.
#
# The review appetite is not one setting for every diff. `LOOP_REVIEW_DEFAULT=on` gives a documentation edit the
# same reader as a change to the native boundary, and nothing in the tree says which diffs a reader is owed for.
# This check reads the declared tiers (`tools/review-tiers.tsv`, whose path it takes from `tools/tooling.json`
# `reviewTiers` — no path is hard-coded here), classifies the paths a diff touched through them, and refuses a
# tier-1 path in a diff that was given no reviewer round. The decision behind the table is the owner's: a committed
# tier table keyed by path, read through the existing path→rules map, never the diff's size.
#
# Two things are read, and neither is a reviewer's note:
#
#   * **the diff** — `--paths <file>` (one path per line) or `--paths -` on stdin, or `--base <commit>`, which reads
#     `git diff --name-only <commit>`. Each path is classified by the highest tier among the rows that match it, so
#     a narrow tier-1 row under a wide tier-0 family is how an exception is declared. A path no row matches is
#     tier 0. A tier-1 path in a diff whose `--reviewed` is not `yes` is refused, and the refusal names the path and
#     its tier.
#   * **the table** — with no diff given, every row is read against the tree: a tier is `0` or `1`, a row carries its
#     reason, its glob matches at least one tracked path (a row no path carries classifies nothing), a tier-1 glob's
#     paths derive at least one rule through `tools/doc-routes.json` (a tier-1 row that no route reaches is the
#     orphan `tools/check-rule-routes.sh` refuses one level up), and the table declares at least one tier-1 row —
#     a table with none asks every diff for no reader at all, which is a silent removal of the rule.
#
# `--max-tier` prints the diff's tier alone and exits 0: it is the mode `tools/loop/review-arm.sh` records on the
# item's report, because the arm records the obligation it read rather than refusing the phase it is inside.
#
# Usage: check-review-tier.sh [--root <dir>] [--tiers <file>] [--routes <file>] [--paths <file>|-] [--base <commit>]
#                             [--reviewed yes|no] [--max-tier]
# Exit: 0 the table stands and the diff owes no unread reader, 1 a refusal, 2 usage or a missing file.
set -uo pipefail

root=""
tiers_arg=""
routes_arg=""
paths_arg=""
base=""
reviewed="no"
max_only=0

die() { printf 'check-review-tier: %s\n' "$1" >&2; exit 2; }
refused=0
refuse() { printf 'check-review-tier: %s\n' "$1" >&2; refused=$((refused + 1)); }

while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || die "--root needs a value"; root="${2:-}"; shift 2 ;;
    --tiers) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || die "--tiers needs a value"; tiers_arg="${2:-}"; shift 2 ;;
    --routes) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || die "--routes needs a value"; routes_arg="${2:-}"; shift 2 ;;
    --paths) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || die "--paths needs a value"; paths_arg="${2:-}"; shift 2 ;;
    --base) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || die "--base needs a value"; base="${2:-}"; shift 2 ;;
    --reviewed) [ $# -ge 2 ] || die "--reviewed needs a value"; reviewed="${2:-}"; shift 2 ;;
    --max-tier) max_only=1; shift ;;
    -h|--help) sed -n '2,32p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) die "unknown argument '$1'" ;;
  esac
done

case "$reviewed" in yes|no) ;; *) die "--reviewed is yes or no, not '$reviewed'" ;; esac

[ -n "$root" ] || root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
[ -d "$root" ] || die "no such root '$root'"
profile="$root/tools/tooling.json"
[ -f "$profile" ] || die "no $profile"
command -v jq >/dev/null 2>&1 || die "jq is required"

# The two paths are the profile's, so a second project adapts one file and no engine names a path.
if [ -z "$tiers_arg" ]; then
  tiers_arg=$(jq -r '.reviewTiers // "tools/review-tiers.tsv"' "$profile") || die "could not read $profile"
fi
if [ -z "$routes_arg" ]; then
  routes_arg=$(jq -r '.docRoutes // "tools/doc-routes.json"' "$profile") || die "could not read $profile"
fi
case "$tiers_arg" in /*) tiers_file="$tiers_arg" ;; *) tiers_file="$root/$tiers_arg" ;; esac
case "$routes_arg" in /*) routes_file="$routes_arg" ;; *) routes_file="$root/$routes_arg" ;; esac
[ -f "$tiers_file" ] || die "no tier table at $tiers_file"
[ -f "$routes_file" ] || die "no path→rules map at $routes_file"

# The rows, read once per call: `<tier>\t<glob>\t<why>`.
rows() { grep -v -e '^[[:space:]]*$' -e '^#' "$tiers_file"; }

# route_globs — every glob of the path→rules map, one per line.
route_globs() { jq -r '.routes[]?.glob // empty' "$routes_file"; }

# matched_by <path> <glob> — the shell's own pattern match, the way `tools/loop/gate.sh` matches a step's glob.
matched_by() { case "$1" in $2) return 0 ;; esac; return 1; }

# tracked_hits <glob> — the tracked paths the row's glob reaches. A row that reaches none is refused in table mode,
# because a glob a rename orphaned classifies no diff and nothing else would say so.
tracked_hits() { git -C "$root" ls-files -z -- ":(glob)$1" 2>/dev/null | tr '\0' '\n' | grep -v -e '^$' || true; }

# tier_of <path> — the highest tier among the rows that match the path; 0 when none does.
tier_of() {
  local p="$1" t g why best=0
  while IFS=$'\t' read -r t g why; do
    [ -n "${g:-}" ] || continue
    matched_by "$p" "$g" || continue
    [ "$t" -gt "$best" ] 2>/dev/null && best="$t"
  done < <(rows)
  printf '%s' "$best"
}

table_check() {
  local t g why line hits first route n=0 tier0=0 tier1=0
  while IFS=$'\t' read -r t g why; do
    [ -n "${g:-}" ] || continue
    n=$((n + 1))
    case "$t" in
      0|1) ;;
      *) refuse "tier=$t glob=$g — a tier is 0 (no reader owed) or 1 (a reader owed)" ; continue ;;
    esac
    [ -n "${why:-}" ] || refuse "tier=$t glob=$g — a row with no reason is refused rather than read as a decision"
    if [ "$t" = 0 ]; then tier0=$((tier0 + 1)); else tier1=$((tier1 + 1)); fi
    hits=$(tracked_hits "$g")
    if [ -z "$hits" ]; then
      refuse "tier=$t glob=$g — no tracked path matches this row"
      continue
    fi
    [ "$t" = 1 ] || continue
    first=$(printf '%s\n' "$hits" | sed -n '1p')
    line=""
    while IFS= read -r route; do
      [ -n "$route" ] || continue
      if matched_by "$first" "$route"; then line="$route"; break; fi
    done < <(route_globs)
    [ -n "$line" ] || refuse "tier=1 glob=$g path=$first — no route of $routes_arg reaches this path"
  done < <(rows)
  if [ "$tier1" -eq 0 ]; then
    refuse "the table declares no tier-1 row — every diff would owe no reader at all"
  fi
  printf 'check-review-tier table: rows=%s tier0=%s tier1=%s\n' "$n" "$tier0" "$tier1"
  [ "$refused" -eq 0 ] || { printf 'check-review-tier: %s refusal(s) in %s\n' "$refused" "$tiers_file" >&2; exit 1; }
  exit 0
}

# No diff given is the table pass; a diff is the classification pass.
if [ -z "$paths_arg" ] && [ -z "$base" ]; then
  table_check
fi

diff_paths() {
  if [ -n "$paths_arg" ]; then
    case "$paths_arg" in
      -) cat ;;
      *) [ -f "$paths_arg" ] || die "no paths file at $paths_arg"; cat "$paths_arg" ;;
    esac
    return 0
  fi
  case "$base" in
    ''|*[!0-9a-fA-F]*) die "--base is a commit, not '$base'" ;;
  esac
  git -C "$root" diff --name-only "$base" 2>/dev/null || die "--base '$base' is not a commit of $root"
}

max_seen=0
count=0
while IFS= read -r path; do
  [ -n "$path" ] || continue
  count=$((count + 1))
  t=$(tier_of "$path")
  [ "$t" -gt "$max_seen" ] && max_seen="$t"
  printf 'check-review-tier: path=%s tier=%s\n' "$path" "$t"
  [ "$t" = 1 ] || continue
  [ "$reviewed" = yes ] && continue
  refuse "tier=1 path=$path — the diff was given no reviewer round"
done < <(diff_paths)

if [ "$max_only" -eq 1 ]; then
  printf '%s\n' "$max_seen"
  exit 0
fi

printf 'check-review-tier: tier=%s paths=%s reviewed=%s\n' "$max_seen" "$count" "$reviewed"
[ "$refused" -eq 0 ] || { printf 'check-review-tier: %s refusal(s)\n' "$refused" >&2; exit 1; }
exit 0
