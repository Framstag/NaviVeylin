#!/usr/bin/env bash
# check-gate-coverage.sh — every tracked path is named by a glob the gate reads, or allowlisted with its reason.
#
# A delta's steps are selected from the paths it touched: `tools/loop/gate.sh` matches each changed path against the
# profile's `<glob>|<command>` pair lists (`LOOP_GATE_SUITES`, `LOOP_GATE_FIRST_STEPS`) and its compiled-pattern list
# (`LOOP_GATE_COMPILED_PATTERNS`). A path no glob names owes no step, and an empty step list is answered with
# `LOOP-GATE: nothing owed` and exit 0 — so the green of a delta nobody measures is indistinguishable from the green
# of one that ran the suite. The selection rule is only as good as the glob table, and until this census the table had
# no counterpart to the invariant `tools/check-rule-routes.sh` enforces for documentation ("a rule no glob reaches is
# red"): a path no glob names is red here, and a new file under a tree nobody measures is a question rather than a
# silent member of a family.
#
# What is read, and how:
#
#   * the profile at `tools/loop/loop.conf`, or `$LOOP_CONF`, **without executing it**: the three lists are read as
#     their literal assignment lines, so a census of a tree is never a side effect of running that tree's profile;
#   * the allowlist at `tools/gate-coverage-allow.txt`, or `$LOOP_GATE_COVERAGE_ALLOW`: one `<glob>|<reason>` row per
#     path or family the gate deliberately does not measure, every row carrying the reason it is ungated;
#   * `git ls-files`, the tracked set — a path nobody has committed cannot be a delta, so it is not the census's
#     question; and a path the index holds while the tree does not is a **deletion**, which owes no step either.
#
# The matcher is the gate's own (`matches` in `tools/loop/gate.sh`, which this copies rather than approximates): a
# path this census calls named is exactly a path the gate owes a step for. A glob of `*` is **not** a name: it is the
# profile's way of saying "every path owes this step", and counting it as a name would excuse every path from being
# named by a step that measures it.
#
# Exit 0 when every tracked path is named or allowlisted; 1 when any path is named by neither, each printed on a
# `LOOP-GATE-COVERAGE-UNNAMED:` line; 2 when the census cannot be taken at all (no profile, no allowlist, a row with
# no reason) — a refusal is not a pass and is never counted as a decision.
#
# Read-only: it writes nothing but its two lines of stdout.

set -uo pipefail

refuse() { printf 'LOOP-GATE-COVERAGE-REFUSED: %s\n' "$1" >&2; exit 2; }

root=$(git rev-parse --show-toplevel 2>/dev/null) || refuse 'this is not a git working tree'
conf=${LOOP_CONF:-$root/tools/loop/loop.conf}
allow=${LOOP_GATE_COVERAGE_ALLOW:-$root/tools/gate-coverage-allow.txt}

[ -f "$conf" ] || refuse "the profile is not readable: $conf"
[ -f "$allow" ] || refuse "the allowlist is not readable: $allow"

value() { # <key> → the profile's literal value, without executing the profile
  local line
  line=$(grep -m1 -E "^$1=" "$conf") || return 1
  line=${line#*=}
  case $line in
    \"*\") line=${line#\"}; line=${line%\"} ;;
    \'*\') line=${line#\'}; line=${line%\'} ;;
  esac
  printf '%s' "$line"
}

pair_globs() { # <glob|command;…> → the globs, space separated, a glob naming every path dropped
  local pair glob out=""
  local IFS=';'
  for pair in $1; do
    case $pair in *'|'*) ;; *) continue ;; esac
    glob=${pair%%|*}
    [ -n "$glob" ] || continue
    [ "$glob" = '*' ] && continue
    out="$out $glob"
  done
  printf '%s' "${out# }"
}

matches() { # <space-separated globs> <path>
  local glob was_f=0
  case $- in *f*) was_f=1 ;; *) set -f ;; esac
  for glob in $1; do
    # shellcheck disable=SC2254 # the glob is the point: a pattern, not a literal
    case "$2" in $glob) [ "$was_f" -eq 1 ] || set +f; return 0 ;; esac
  done
  [ "$was_f" -eq 1 ] || set +f
  return 1
}

suites=$(value LOOP_GATE_SUITES) || suites=""
first=$(value LOOP_GATE_FIRST_STEPS) || first=""
compiled=$(value LOOP_GATE_COMPILED_PATTERNS) || compiled=""
[ -n "$suites$first$compiled" ] || refuse "no glob list of the profile could be read: $conf"
name_globs="$(pair_globs "$suites") $(pair_globs "$first") $compiled"

allow_globs=""
ln=0
while IFS= read -r row || [ -n "$row" ]; do
  ln=$((ln+1))
  case $row in ''|'#'*) continue ;; esac
  case $row in
    *'|'*) ;;
    *) refuse "the allowlist row $ln carries no reason: $row" ;;
  esac
  glob=${row%%|*}
  reason=${row#*|}
  [ -n "$glob" ] || refuse "the allowlist row $ln names no path: $row"
  [ -n "${reason//[[:space:]]/}" ] || refuse "the allowlist row $ln carries no reason: $row"
  allow_globs="$allow_globs $glob"
done < "$allow"

tracked=0 named=0 listed=0 unnamed=0
while IFS= read -r path; do
  # A path the index holds and the tree does not is a **deletion**, and a deletion owes no step: without this line no
  # change could remove a file at all — the census called the removed path unnamed until the run committed it, which is
  # after the gate (issue #1823; the root residue was allowlisted instead of deleted for exactly this reason).
  [ -e "$root/$path" ] || continue
  tracked=$((tracked+1))
  if matches "$name_globs" "$path"; then named=$((named+1)); continue; fi
  if matches "${allow_globs# }" "$path"; then listed=$((listed+1)); continue; fi
  unnamed=$((unnamed+1))
  printf 'LOOP-GATE-COVERAGE-UNNAMED: %s\n' "$path"
done < <(cd "$root" && git ls-files)

printf 'LOOP-GATE-COVERAGE: tracked=%d named=%d allowlisted=%d unnamed=%d\n' \
  "$tracked" "$named" "$listed" "$unnamed"
[ "$unnamed" -eq 0 ] || exit 1
exit 0
