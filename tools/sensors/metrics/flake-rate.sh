#!/usr/bin/env bash
# flake-rate.sh — the flake row's measurement: every case the loop's own gate logs report **red and green on one
# commit under test** inside the window.
#
# The tree identity is the whole rule (issue #1365). A case red in one gate run and green in the next is the most
# expensive question the loop asks a person — it decides whether a rework is owed — and without the commit the
# verdicts were taken on, the row would file every case that was ever red, which is noise. Two verdicts on **one**
# `LOOP-GATE-TREE: head=<sha> diff=<sha>` tree is a fact; the same case red on two different commits is two trees
# and never a flake, and this reader keeps them as two unrelated reds.
#
# The commit under test is the whole of that line, not `head=` alone: two items of one run share the run's base, so
# they share `head=` and differ only in `diff=` — their deltas. A case that fails in one item's tree and passes in
# the other item's is two deltas, not one flake, and reading the diff with the head is what keeps a run's items
# from arriving as each other's flakes. The same tree measured twice — a gate re-run before anything moved — is
# the case this row exists for.
#
# It does not re-implement the verdicts. It reads the gate logs the tree already keeps — the item's own record,
# `.pi/issue-loop/items/<item>/gate*.log` beside its `events.jsonl` — and every log of the same shape named in
# `SENSORS_GATE_LOGS`, so a run and the pipeline's own run for the same commit can never disagree about what a
# verdict is. A gate log carries one `PASS <case>` / `FAIL <case>` line per case, and the
# `LOOP-GATE-TREE: head=<sha> diff=<sha>` line of the commit those cases ran on. A `--from-git <sha>` step is that
# same commit's own suite, so its lines count with it; the base-red pre-flight writes its own `base-red.log`, which
# this reader never opens — a red the base carries is not the delta's flake.
#
# One condition per **case**, never one per flip: the fingerprint's one field is `case`, the claim carries the
# commits, both verdict counts and the runs that disagree, and the registry's `maxFilings` bounds a bad week. A
# case that flipped four times arrives as one condition with four commits in its claim, which is the only shape a
# reader can act on.
#
# Inputs (set by `run.sh`): SENSORS_THRESHOLD, SENSORS_ROOT, SENSORS_NAMESPACE, SENSORS_CONDITIONS.
# The window is `SENSORS_FLAKE_WINDOW_DAYS` (default 7) against `SENSORS_NOW`; further sources are
# `SENSORS_GATE_LOGS`, a colon-separated list of files or directories (a directory contributes its `*.log`).
set -uo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/sensors/lib.sh
source "$here/../lib.sh"

bound="${SENSORS_THRESHOLD:-0}"
root="${SENSORS_ROOT:-$(cd "$here/../../.." && pwd)}"
now="${SENSORS_NOW:-}"
case "$now" in ''|*[!0-9]*) now=$(date +%s) ;; esac
window_days="${SENSORS_FLAKE_WINDOW_DAYS:-7}"
case "$window_days" in ''|*[!0-9]*) window_days=7 ;; esac
since=$((now - window_days * 86400))

# The window is the log's own age: a gate log is written when the gate ran, so its mtime is when those verdicts
# were taken. A log with no readable mtime is left out rather than counted as new.
mtime_of() {
  local mtime
  mtime=$(stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || printf '0')
  case "$mtime" in ''|*[!0-9]*) mtime=0 ;; esac
  printf '%s' "$mtime"
}

logs=()
seen_logs=0
archive="$root/.pi/issue-loop/items"
if [ -d "$archive" ]; then
  for log in "$archive"/*/gate*.log; do
    [ -f "$log" ] || continue
    seen_logs=$((seen_logs + 1))
    [ "$(mtime_of "$log")" -ge "$since" ] || continue
    logs+=("$log")
  done
fi
if [ -n "${SENSORS_GATE_LOGS:-}" ]; then
  IFS=':' read -r -a extra_paths <<< "${SENSORS_GATE_LOGS}"
  for extra in "${extra_paths[@]}"; do
    [ -n "$extra" ] || continue
    if [ -d "$extra" ]; then
      for log in "$extra"/*.log; do
        [ -f "$log" ] || continue
        seen_logs=$((seen_logs + 1))
        [ "$(mtime_of "$log")" -ge "$since" ] || continue
        logs+=("$log")
      done
    elif [ -f "$extra" ]; then
      seen_logs=$((seen_logs + 1))
      [ "$(mtime_of "$extra")" -ge "$since" ] || continue
      logs+=("$extra")
    fi
  done
fi

# One line per verdict: the commit it was taken on, the case, the verdict and the run it belongs to. The head
# line is read positionally, so a log a second gate appended to attributes each half to its own commit.
verdicts=""
if [ "${#logs[@]}" -gt 0 ]; then
  verdicts=$(awk -F'[= ]' '
    FILENAME ~ /\/items\// { n = split(FILENAME, p, "/"); run = p[n-1] "/" p[n] }
    FILENAME !~ /\/items\// { n = split(FILENAME, p, "/"); run = "external/" p[n] }
    $1 == "LOOP-GATE-TREE:" && $2 == "head" { head = $3; diff = $5; next }
    ($1 == "PASS" || $1 == "FAIL") && head != "" && head != "-" {
      printf "%s\t%s\t%s\t%s\t%s\n", head, diff, $2, $1, run
    }' "${logs[@]}")
fi

# A case flips on a commit when that commit carries at least one of each verdict. Anything else — red twice,
# green twice, red here and green there — is not a flake and never reaches a finding.
flips=""
if [ -n "$verdicts" ]; then
  flips=$(printf '%s\n' "$verdicts" | awk -F'\t' '
    { k = $1 "\t" $2 "\t" $3
      if (!(k in seen)) { seen[k] = 1; order[++n] = k }
      if ($4 == "FAIL") red[k]++; else green[k]++
      runs[k] = (k in runs) ? runs[k] ", " $5 : $5 }
    END { for (i = 1; i <= n; i++) { k = order[i]
            if (red[k] > 0 && green[k] > 0) {
              split(k, f, "\t")
              printf "%s\t%s\t%s\t%d\t%d\t%s\n", f[3], f[1], f[2], red[k], green[k], runs[k]
            } } }')
fi

# Folded per case: the measurement is the number of commits the case flipped on inside the window, and the claim
# lists every one of them with both verdicts, so the reader never re-runs the gate to see what disagreed.
by_case=""
if [ -n "$flips" ]; then
  by_case=$(printf '%s\n' "$flips" | sort -k1,1 -k2,2 -k3,3 | awk -F'\t' '
    { if ($1 != kase) { if (kase != "") print kase "\t" count "\t" claim; kase = $1; count = 0; claim = "" }
      count++
      seg = "commit " substr($2, 1, 7) " (diff " substr($3, 1, 8) ")" " red " $4 "x green " $5 "x (" $6 ")"
      claim = (claim == "") ? seg : claim "; " seg }
    END { if (kase != "") print kase "\t" count "\t" claim }')
fi

present=""
findings=0
while IFS=$'\t' read -r case_name measure claim; do
  [ -n "$case_name" ] || continue
  fields=$(jq -nc --arg c "$case_name" '{kind: "flake-rate", case: $c}')
  fingerprint=$(sensors_fingerprint "$fields" "case")
  present="$present $fingerprint"
  findings=$((findings + 1))
  printf 'flake: %s flipped on %s commit(s) in the last %s day(s) (bound %s) — %s\n' \
    "$case_name" "$measure" "$window_days" "$bound" "$claim" >&2
  if sensors_compare "$measure" "$bound" greater-than; then
    sensors_emit "$fingerprint" "$measure" violation "$fields" "" \
      "flake: $case_name reports red and green on one commit" \
      "$case_name: $claim"
  else
    sensors_emit "$fingerprint" "$measure" clear "$fields" "" \
      "no case reports two verdicts on one commit" \
      "$case_name: $claim"
  fi
done <<< "$by_case"

# A run that measured logs and found no flip still owes a verdict: a row that prints nothing is read as a failed
# check, so the absence of a condition is printed as the row's own clear. An archive with no gate log in the window
# is a different fact and names itself, so a red run never arrives as "nothing flips".
if [ "$findings" -eq 0 ]; then
  if [ "${#logs[@]}" -eq 0 ]; then
    token=stream-absent
    if [ "$seen_logs" -eq 0 ]; then
      claim="no-gate-log: there is no gate log under $archive or in SENSORS_GATE_LOGS"
    else
      claim="no-gate-log: no gate log of the last $window_days day(s) — $seen_logs older one(s) exist"
    fi
  else
    token=none
    claim="measured: ${#logs[@]} gate log(s) of the last $window_days day(s), no case carries both verdicts on one commit"
  fi
  fields=$(jq -nc --arg c "$token" '{kind: "flake-rate", case: $c}')
  fingerprint=$(sensors_fingerprint "$fields" "case")
  present="$present $fingerprint"
  sensors_emit "$fingerprint" 0 clear "$fields" "" \
    "no case reports two verdicts on one commit" "$claim"
fi

# Every condition this row owns and no longer reports has settled — the identity comes from the issue's own body
# record, so the clearing finding names the case that stopped flipping.
while IFS= read -r case_name; do
  [ -n "$case_name" ] || continue
  fields=$(jq -nc --arg c "$case_name" '{kind: "flake-rate", case: $c}')
  fingerprint=$(sensors_fingerprint "$fields" "case")
  case " $present " in *" $fingerprint "*) continue ;; esac
  sensors_emit "$fingerprint" 0 clear "$fields" "" \
    "the case no longer reports two verdicts on one commit" \
    "$case_name: no commit of the last $window_days day(s) carries both verdicts"
done < <(jq -r '.[]? | select(.state == "OPEN") | .condition.case // ""' <<< "${SENSORS_CONDITIONS:-[]}")
