#!/usr/bin/env bash
# repair-change.sh — put an item's change documents back from the patch its own attempt left (issue #1162).
#
# Why this exists: the pre-screen refuses an item whose change is `change-unreadable` — a live directory with no
# `design.md` — and one shape of that refusal is a directory a *finished* attempt wrote and left inside
# `items/<n>/leftover-from-killed-run.patch`. Measured 2026-12-02: `#972` and `#1120` were each excluded for a
# `design.md` their own patches carried, and putting it back was a hand pass of twenty minutes apiece.
#
# What it does, and what it does not: it copies the *documents* an item's patch adds under `openspec/changes/<name>/` into
# the live directory the item names, with the `x-issue` the checker and the hygiene gate read. It copies no code: the source
# hunks of an old patch are the next round's business, not this tool's. `--dry-run` (the default is to report and change
# nothing) prints what it would write.
#
# Usage: repair-change.sh <issue> [--apply] [--root <dir>]
set -uo pipefail
cd "$(dirname "$0")/../.." || exit 2
root=$PWD
issue=""
change_arg=""
apply=0
while [ $# -gt 0 ]; do
  case "$1" in
    --apply) apply=1; shift ;;
    --change) [ $# -ge 2 ] || { printf 'repair-change: --change needs a value\n' >&2; exit 2; }; change_arg="$2"; shift 2 ;;
    --root) [ $# -ge 2 ] || { printf 'repair-change: --root needs a value\n' >&2; exit 2; }; root="$2"; shift 2 ;;
    --help|-h) sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) printf 'repair-change: unknown option %s\n' "$1" >&2; exit 2 ;;
    *) [ -n "$issue" ] && { printf 'repair-change: one issue at a time\n' >&2; exit 2; }; issue="$1"; shift ;;
  esac
done
case "$issue" in ''|*[!0-9]*) printf 'usage: repair-change.sh <issue> [--apply]\n' >&2; exit 2 ;; esac

item_dir="$root/.pi/issue-loop/items/$issue"
patch="$item_dir/leftover-from-killed-run.patch"
[ -f "$patch" ] || { printf 'repair-change: #%s carries no kept patch (%s)\n' "$issue" "$patch"; exit 1; }

# The live change directory the item names, from its own body; absent means the item names none and there is nothing to
# repair toward. `list.sh --id` resolves a pre-migration `§N`, not a tracker number, so the body comes from the tracker
# itself — the same reader every other tool here uses.
body=$(gh issue view "$issue" --json body --jq '.body // ""' 2>/dev/null || true)
change="$change_arg"
[ -n "$change" ] || change=$(printf '%s' "$body" | grep -oE 'openspec/changes/[a-z0-9-]+' | head -1 | sed 's|openspec/changes/||')
[ -n "$change" ] || { printf 'repair-change: #%s names no change directory — nothing to repair\n' "$issue"; exit 1; }
live="$root/openspec/changes/$change"

# The documents the patch adds, under whichever archive name the attempt used: the same change, archived.
docs=$(grep -oE '^\+\+\+ b/openspec/changes/(archive/[0-9-]+)?[a-z0-9-]+/(design|proposal|tasks)\.md$' "$patch" |
  sed -e 's|^+++ b/||' | sort -u)
[ -n "$docs" ] || { printf 'repair-change: #%s patch carries no change documents\n' "$issue"; exit 1; }

missing=""
for f in design.md proposal.md tasks.md; do
  printf '%s\n' "$docs" | grep -q "/$f$" || continue
  [ -f "$live/$f" ] && continue
  missing="$missing $f"
done
[ -n "$missing" ] || { printf 'repair-change: #%s change already holds its documents (%s)\n' "$issue" "$live"; exit 0; }

printf 'repair-change: #%s → %s\n' "$issue" "openspec/changes/$change"
printf '  would restore:%s\n' "$missing"
[ "$apply" -eq 1 ] || { printf '  (dry run — pass --apply to write)\n'; exit 0; }

cd "$root" || exit 2
mkdir -p "$live"
for f in $missing; do
  src=$(printf '%s\n' "$docs" | grep "/$f$" | head -1)
  # the document is the patch's added lines for that file, minus the diff header
  awk -v want="+++ b/$src" '
    $0 == want { on = 1; next }
    on && /^diff --git / { exit }
    on && /^\+/ && !/^\+\+\+/ { print substr($0, 2) }
  ' "$patch" > "$live/$f"
  printf '  restored %s (%s lines)\n' "$f" "$(wc -l < "$live/$f")"
done
[ -f "$live/.openspec.yaml" ] || printf 'schema: spec-driven\ncreated: %s\nx-issue: %s\n' "$(date +%Y-%m-%d)" "$issue" > "$live/.openspec.yaml"
grep -q '^x-issue:' "$live/.openspec.yaml" || printf 'x-issue: %s\n' "$issue" >> "$live/.openspec.yaml"
printf 'repair-change: #%s repaired — the readiness check reads %s next\n' "$issue" "openspec/changes/$change/design.md"
