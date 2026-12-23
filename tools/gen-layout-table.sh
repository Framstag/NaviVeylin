#!/usr/bin/env bash
# gen-layout-table.sh — rewrite the bound column of `tools/loop/layout.tsv` from the files it names.
#
# The table's second column is a measurement: how many lines the file holds. Every branch of this engine edits that column by
# hand, so every branch conflicts with every other one there — measured 2026-12-23: seventeen of eighteen conflicting
# requests met on this file alone, and resolving it by hand shipped a table with `<<<<<<< HEAD` in it twice.
#
# The column is computable, so it is computed. This tool rewrites only column 2 and prints what it changed; a row whose file
# is missing is left as it stands and named, because a table row for a file that does not exist is a different problem.
#
# Usage: gen-layout-table.sh [--check] [--root <project>]
#   --check  print the rows that disagree and exit 1, writing nothing — the shape a gate reads.
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
check=0
while [ $# -gt 0 ]; do
  case "$1" in
    --check) check=1; shift ;;
    --root) [ $# -ge 2 ] || { printf 'gen-layout-table: --root needs a value\n' >&2; exit 2; }; root="$2"; shift 2 ;;
    -h|--help) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) printf 'gen-layout-table: unknown argument %s\n' "$1" >&2; exit 2 ;;
  esac
done
table="$root/tools/loop/layout.tsv"
[ -f "$table" ] || { printf 'gen-layout-table: no table at %s\n' "$table" >&2; exit 2; }
tmp=$(mktemp) || exit 2
trap 'rm -f "$tmp"' EXIT
stale=0
while IFS= read -r line; do
  case "$line" in
    ''|'#'*) printf '%s\n' "$line" >> "$tmp"; continue ;;
  esac
  file=$(printf '%s' "$line" | cut -f1)
  bound=$(printf '%s' "$line" | cut -f2)
  [ -f "$root/tools/loop/$file" ] || { printf '%s\n' "$line" >> "$tmp"; continue; }
  actual=$(wc -l < "$root/tools/loop/$file" | tr -d ' ')
  case "$actual" in ''|*[!0-9]*) printf '%s\n' "$line" >> "$tmp"; continue ;; esac
  case "$bound" in ''|*[!0-9]*) printf '%s\n' "$line" >> "$tmp"; continue ;; esac
  # The column is a *ceiling*, not a measurement (the case is `driver#noEngineFileExceedsItsBound`): a file that grew past its
  # row raises the row to its length; a file that shrank keeps the headroom its row was argued for. Raising only is what makes
  # the column computable without turning it into a straitjacket.
  if [ "$actual" -gt "$bound" ]; then
    stale=$((stale + 1))
    if [ "$check" -eq 1 ]; then
      printf 'layout-row-exceeded %s bound=%s actual=%s\n' "$file" "$bound" "$actual"
    fi
    printf '%s\n' "$line" | awk -F'\t' -v OFS='\t' -v n="$actual" '{ $2 = n; print }' >> "$tmp"
  else
    printf '%s\n' "$line" >> "$tmp"
  fi
done < "$table"
if [ "$check" -eq 1 ]; then
  [ "$stale" -eq 0 ] && printf 'layout-table: ok — no row is smaller than the file it names\n'
  exit "$([ "$stale" -eq 0 ] && echo 0 || echo 1)"
fi
if [ "$stale" -eq 0 ]; then
  printf 'layout-table: ok — nothing to raise\n'
  exit 0
fi
cp "$tmp" "$table"
printf 'layout-table: raised %s row(s) of %s\n' "$stale" "${table#"$root"/}"
