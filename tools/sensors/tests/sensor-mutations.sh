#!/usr/bin/env bash
# The sensor change's falsification harness (`revert-check`): one mutation per assert, each applied to the
# shipped script, the named case run, the file restored, and the case run again. A mutation that leaves its
# case green is a case that is not evidence, so this script fails when that happens.
#
# It mutates the working tree, so it is a **change-time** step and never a CI step: the build pipeline lists
# the mutations (`--list`) and does not run them, exactly as it does for the issue tooling's and the loop's
# mutation harnesses.
#
# Usage: bash tools/sensors/tests/sensor-mutations.sh --list          # one line per mutation: <task> <case> <what changes>
#        bash tools/sensors/tests/sensor-mutations.sh [--only <task>] # run them all (or one), restoring after each
# Exit:  0 every mutation behaved, 1 one did not, 2 usage/environment.
set -uo pipefail

root=$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel 2>/dev/null) || root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
cd "$root" || exit 2

only=""
case "${1:-}" in
  --list) mode=list ;;
  --only) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0" .sh)" "$1" >&2; exit 2; }; mode=run; only="${2:-}" ;;
  ""|--run) mode=run ;;
  -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
  *) echo "sensor-mutations: unknown argument $1" >&2; exit 2 ;;
esac

# <task>@<file>@<sed-expression>@<case>@<what the mutation makes untrue> — `@` separates the fields because
# a sed expression uses `|` as its own delimiter.
MUTATIONS=(
  '8.1@tools/sensors/guard.sh@s/if \[ "$head_sha" != "$remote_sha" \]; then/if false; then/@guard#refusesOffMain@HEAD is the remote main branch'
  '8.2@.github/workflows/sensors.yml@s/^on:$/on:\n  pull_request:/@workflow#onlyTwoTriggers@the trigger cap — schedule and dispatch only'
  '8.3@tools/issues/close.sh@s/if \[ "$owned" != "true" \]; then/if false; then/@close#sensorScopeRefusesAForeignIssue@a check closes only what carries its own label'
  '8.4@tools/sensors/run.sh@s/error) sensors_fail_row "$id" "$(jq -r '"'"'.measurement'"'"' <<< "$finding")" ;;/error) sensors_outcome_clear "$row" "$id" "$finding" "$issues" ;;/@run#errorIsNeverTreatedAsClear@a failed check posts nothing and fails the run'
  '8.5@tools/sensors/run.sh@s/run=$(sensors_counter "$body" clear-run); run=$((run + 1))/run=$(sensors_counter "$body" clear-run); run=$((run + 2))/@run#hysteresisBothDirections@a close needs N consecutive clear runs'
  '8.6@tools/sensors/run.sh@s/if \[ "$occurrence" -ge "$k" \]; then/if false; then/@run#escalatesPastKRecurrences@past K recurrences a check stops reopening'
  '8.7@tools/issues/reopen.sh@s/if \[ "$state" != "CLOSED" \] || \[ "$state_reason" != "completed" \]; then/if [ "$state" != "CLOSED" ]; then/@reopen#refusesANotPlannedClosure@only a completed closure is reopened'
  '8.8@tools/issues/create.sh@s|fingerprint=$(jq -r '"'"'.fingerprint // empty'"'"' <<< "$finding")|fingerprint="$sensor_id"|@sensors#brokenMainFingerprintDistinguishesCauses@the condition fingerprint, not the check id, is the anchor'
  '8.9@tools/sensors/run.sh@s|cmd=$(sensors_row_field "$row" cmd)|cmd="tools/sensors/metrics/build-duration.sh"|@sensors#engineNamesNoProjectValue@every row'"'"'s command comes from the registry'
  '8.10@tools/sensors/run.sh@s/for id in \$rows_list; do/for id in; do/@run#rowsRefusesAnUndeclaredId@a row a step names must be a row the registry declares'
  '8.11@.github/workflows/sensors.yml@s/conclusion == /conclusion != /@workflow#aRedRecordRunsNoRecordRow@the record rows wait for a build that succeeded'
  '8.12@tools/sensors/lib.sh@s/ minutes="${3:-1}" back=0/ minutes=1 back=0/@run#aDelayedTickSelectsTheRowsItWasScheduledFor@the window reaches back over the minutes since the previous tick'
  '8.13@.github/workflows/sensors.yml@s/ --since / /g@workflow#theTickDeclaresItsWindow@every scheduled tick declares the interval it selects over'
  '8.14@tools/sensors/run.sh@s/sensors_die "run: --within/: "run: --within/@run#theWindowDoesNotSelectThePreviousTicksRow@a window that is not a count of minutes is refused'
  '8.15@tools/sensors/lib.sh@s|condition:\[ \]\*\\\\{.*\\\\}|condition:[ ]*[^>]*|@sensors#aRecordedConditionParsesToItsObject@the recorded condition parses to its object, not to the marker tail'
  '8.16@tools/sensors/guard.sh@s|\[ "$status" -eq "$SENSORS_UNREACHABLE" \]|[ "$status" -eq 0 ]|@guard#eachCheckHasItsOwnReason@the identity guard reports an unread tracker instead of turning it into a verdict (issue #231)'
  '8.17@tools/sensors/metrics/source-size.sh@s/sensors_compare "$lines" "$threshold" greater-than/sensors_compare "$lines" "$threshold" below-floor/@sensors#sourceSizeRow@a file past the row bound is a violation'
  '8.18@tools/sensors/run.sh@s/record=$(sensors_record_clear "$row" "$id" "$finding" "$issues")/record=""/@run#aClearWithNoIssueReachesTheRecord@a clear with no condition issue reaches the tracker on the row'"'"'s record (issue #257)'
  '8.19@tools/sensors/metrics/metadata-invariant.sh@s/"$fingerprint" "drifted" violation/"$fingerprint" "drifted" clear/@sensors#metadataDriftRow@a drifted priority pair is a condition, not a clear (issue #292)'
  '8.20@tools/sensors/lib.sh@s#+ \[ (\$issue.body // "") |#+ [ ("") |#@report#aFiledRowIsReported@the filing marker in the issue body is part of the row history (issue #668)'
  '8.21@tools/sensors/run.sh@s|baseline=$(sensors_last_marker "$issues")|baseline=""|@run#aFilingSetsTheBaseline@the baseline is the newest marker the row carries, a filing included (issue #668)'
  '8.22@tools/sensors/lib.sh@s#fingerprint: ((((.marker // "")#fingerprint: (((($issue.body // "")#@report#aTrendIsBetweenOneCondition@the marker carries its condition fingerprint, not the one the issue body would give it (issue #668)'
  '8.23@tools/sensors/run.sh@s/if \[ "$SENSORS_FILED" -ge "$SENSORS_MAX_FILINGS" \]; then/if false; then/@run#aRowPastItsBoundFilesItsBoundAndOneSummary@a run files at most the bound its row declares (issue #666)'
  '8.24@tools/sensors/run.sh@s/if \[ "$count" -eq 0 \]; then/if false; then/@run#aRowUnderItsBoundFilesNoSummary@a summary is filed only when the bound left a condition over (issue #666)'
  '8.25@tools/sensors/run.sh@s/if \[ "$reason" != "completed" \]; then/if false; then/@run#aSummaryClosedByAPersonIsNotReopened@a summary a person closed is annotated, never reopened (issue #666)'
  '8.26@tools/sensors/run.sh@s/\[ "$SENSORS_FAILED" -eq "$failed_before" \] || return 0/:/@run#aFailedCheckDoesNotClearTheSummary@a run in which a finding failed clears no summary (issue #666)'
  '8.27@tools/sensors/run.sh@s/  sensors_unfiled_lines "$3"/  : /@run#aSecondOverBoundRunListsWhatItDidNotFile@each over-bound run names the conditions it did not file (issue #666)'
  '8.28@tools/sensors/metrics/source-size.sh@s|\x27:(exclude)openspec/changes/\x27||@sensors#sourceSizeSkipsTheChangeTree@the change tree is not the source tree, so a frozen evidence copy is not a condition (issue #670)'
  '8.29@tools/sensors/run.sh@s/if \[ "\$SENSORS_TRIGGER" = "schedule" \] && \[ -z "\$baseline" \]; then/if [ -z "$baseline" ]; then/@run#aDispatchedFirstExerciseRecordsItsMeasurement@only the unattended tick reports a first exercise, so a dispatched run still records it (issue #667)'
  '8.30@tools/sensors/run.sh@s/if \[ "\$SENSORS_TRIGGER" = "schedule" \] && \[ -z "\$baseline" \]; then/if false; then/@run#aFirstExerciseOnATickReportsInsteadOfFiling@a row with no measurement on record is reported by the tick and never filed (issue #667)'
  '8.31@tools/sensors/sensors.json@s/"threshold": 2000000,/"threshold": 1000000,/@hotspot#theBoundIsAboveOneChangedFile@a churn row bound is above the largest file it watches, so one change of a path it merely contains is not a condition (issue #665)'
  '8.40@tools/sensors/lib.sh@s/ threshold comparison consecutive/ threshold consecutive/@guard#refusesARowWithoutAComparison@a row names the direction its bound is read in, so no script default decides it'
  '8.41@tools/sensors/lib.sh@s/== 2) exit 2/== 99) exit 2/@lib#aCadenceItCannotReadIsNotADecision@a cadence the engine cannot read answers cannot-tell, never not-due'
  '8.42@tools/sensors/run.sh@s/      1) continue ;;/      1|2) continue ;;/@run#anUnreadableCadenceIsNotASilentSkip@a selection that cannot read a cadence refuses, instead of ending green with no row selected'
  '8.32@tools/sensors/metrics/doc-context.sh@s/sensors_compare "$bytes" "$threshold" greater-than/sensors_compare "$bytes" "$threshold" below-floor/@sensors#routedSectionSizeRow@a routed section past the row bound is a violation (issue #197)'
  '8.33@tools/sensors/metrics/doc-context.sh@s/sensors_compare "$size" "$threshold" greater-than/sensors_compare "$size" "$threshold" below-floor/@sensors#entryDocumentSizeRow@an entry document past its own row bound is a violation (issue #197)'
  '8.34@tools/sensors/hotspot-report.sh@s|^      case "$path" in openspec/changes/\*) continue ;; esac$|      :|@hotspot#theChangeTreeIsNotAWatchPath@the change tree is not the source tree, so a device log a run left as evidence is not a watched path (issue #670)'
  '8.35@tools/sensors/hotspot-report.sh@s/"outside-scope" clear/"0" clear/@hotspot#theChangeTreeIsNotAWatchPath@a path the row no longer watches clears on its own identity, with no score invented for it (issue #670)'
  '8.36@tools/sensors/lib.sh@s|printf \x27row-type-unmapped: %s\\n\x27 "$value"|:|@Registry#everyRowIsComplete@a class the registry type mapping does not cover is refused before any filing'
  '8.37@tools/sensors/run.sh@s|--arg type "$(sensors_row_type "$row")"|--arg type ""|@run#aFilingCarriesTheRowsType@the filing carries the type its row declares (issue #1070)'
  '8.38@tools/sensors/run.sh@s|--arg claim "$claim" --arg type "$(sensors_row_type "$row")"|--arg claim "$claim" --arg type ""|@run#aRecordIssueCarriesTheRowsType@the record a green row files carries the row type too (issue #1071)'
  '8.39@tools/sensors/lib.sh@s/--state all --label "\$label" --limit/--state all --limit/@lib#theRowsItemsAreNotOnlyTheNewestPage@the row read asks the tracker for the set its declaration selects (issue #1097)'
  '3.1@tools/sensors/metrics/doc-context.sh@s#sensors_compare "$size" "$threshold" greater-than || continue#sensors_compare "$size" "$threshold" below-floor || continue#@sensors#documentSizeRow@a normative document past the row bound is a violation (design D4)'
  '3.2@tools/sensors/metrics/doc-context.sh@s#if \[ "$scope" = "normative-purity" \]; then#if false; then#@layers#aFigureInANormativeDocumentIsACondition@a measured figure inside a normative document is a condition (documentation-ownership, "A normative document carries no rationale and no procedure")'
  '4.7@tools/sensors/metrics/sonar-reliability.sh@s/sensors_fingerprint "$fields" "rule"/sensors_fingerprint "$fields" "severity"/@sensors#oneRuleIsOneCondition@the condition identity is the rule, not the band it happens to be measured at'
  '4.8@tools/sensors/metrics/sonar-maintainability.sh@s/"$count" violation/"0" violation/@sensors#aShrinkingRuleKeepsItsItem@a shrunken rule records the smaller measurement it holds'
  '4.9@tools/sensors/metrics/sonar-reliability.sh@s/select(.state == "OPEN")/select(.state == "CLOSED")/@sensors#aClearedRuleClosesItsItem@a recorded open condition is the one a clear names'
  '4.10@tools/sensors/metrics/sonar-reliability.sh@s/sensors_fingerprint "$fields" "rule"/sensors_fingerprint "$fields" "rule severity"/@sensors#severityIsNotTheIdentity@a severity change is the same item, not a second one'
  '4.11@tools/sensors/sensors.json@s/"id": "sonar-reliability",/"id": "sonar-reliability",\n      "maxFilings": 5,/@sensors#theAnalysisRowsDeclareNoFilingCap@no analysis row declares a filing cap of its own (design D7)'
  '4.12@tools/sensors/run.sh@s/-ge "$SENSORS_MAX_FILINGS" \]; then/-ge 100 ]; then/@sensors#aMultipliedKindSetIsListed@a run files at most the bound its row carries, and the rest leaves as one summary'
  '4.13@tools/sensors/metrics/sonar-maintainability.sh@s/"\$rule: maintainability findings at or above the floor"/"a maintainability finding"/@sensors#aConditionTitleNamesItsRule@a condition title names the rule it is filed for, so one row'"'"'s items are distinguishable'
  '4.14@tools/sensors/metrics/sonar-reliability.sh@s/"\$rule: reliability findings at or above the floor"/"a reliability finding"/@sensors#aConditionTitleNamesItsRule@the reliability row titles its conditions by rule as well'
  '5.4@.github/workflows/sensors.yml@s/--workflow sonar.yml --artifact sonar-findings/--workflow sonar.yml --artifact scan-inputs/@workflow#theFindingsRecordIsFetchedBeforeItsRowsRun@the findings record is fetched from its own artifact'
  '5.5@.github/workflows/sensors.yml@s/echo "findings-ready=false"/echo "findings-ready=true"/@workflow#theFindingsReadinessIsReportedApart@a record that is not there is reported as not-ready, not as ready'
  '1.5@tools/sensors/metrics/package-cohesion.sh@s/floor=\$(row_field minFiles)/floor=0/@packageCohesion#aRowBelowTheFileFloorReportsNothing@the file floor is the row'"'"'s own field, so a row below it is silent rather than measured'
  '1.6@tools/sensors/metrics/package-cohesion.sh@s/ && !(words\[i\] in keyword)//@packageCohesion#aDeclarationKeywordIsNotATypeName@a declaration keyword is not recorded as a declared top-level type name'
  '10.1@tools/sensors/report.sh@s/\$2 - from/2 - from/@sensors#reportStatesARowsAge@the age is the days since the newest measurement, not a literal subtracted from it (issue #1355)'
  '10.2@tools/sensors/report.sh@s/exit "\$SENSORS_STALE"/exit "\$SENSORS_OK"/@sensors#reportReddensOnANeverMeasuredRow@a report that named a stale row ends with the stale status (issue #1355)'
  '11.1@tools/sensors/run.sh@s|--unmeasured) unmeasured=1; shift ;;|--unmeasured) shift ;;|@run#unmeasuredSelectsTheRowsWithNoRecord@the --unmeasured selector filters the rows with no measurement on record'
  '11.2@.github/workflows/sensors.yml@s|^        if: always() && steps.record.outputs.ready == .true.$|        if: always()|@workflow#theReportIsGatedOnTheRecord@the report is gated on the record it would report'
  '11.3@tools/sensors/report.sh@s|; a dispatch with --unmeasured --apply records its first measurement||@sensors#reportReddensOnANeverMeasuredRow@the stale line names the dispatch that records the first measurement'
  '11.4@tools/issues/create.sh@s|index($label)) != null|index($label)) == null|@run#aConditionIsNotAnotherRowsDuplicate@a sensor filing keeps the items of its own row and not another row'
  '12.1@tools/sensors/metrics/doc-context.sh@s/bytes\[\$4\] += cost\[key\]/bytes[$4] = cost[key]/@sensors#routedRowSizeRow@a routing row costs the sections it names summed, not the last one it names (issue #1354)'
  '12.2@tools/sensors/metrics/doc-context.sh@s/\$1 == r { print \$2; exit }/\$1 == r { exit }/@sensors#routedRowSizeClearsWhenTheRowShrinks@a recorded row condition inside the bound clears under its own identity (issue #1354)'
)

if [ "$mode" = "list" ]; then
  for entry in "${MUTATIONS[@]}"; do
    IFS='@' read -r task file expr case_name what <<< "$entry"
    printf '%s %s — %s (%s)\n' "$task" "$case_name" "$what" "$file"
  done
  exit 0
fi

backup_dir=$(mktemp -d) || exit 2
trap 'rm -rf "$backup_dir"' EXIT

pass=0
fail=0
for entry in "${MUTATIONS[@]}"; do
  IFS='@' read -r task file expr case_name what <<< "$entry"
  if [ -n "$only" ] && [ "$only" != "$task" ]; then
    continue
  fi
  backup="$backup_dir/$(printf '%s' "$file" | tr '/' '_')"
  cp "$file" "$backup"
  if ! sed -i "$expr" "$file"; then
    printf 'MUTATION %s: could not apply the mutation to %s\n' "$task" "$file" >&2
    cp "$backup" "$file"
    fail=$((fail + 1))
    continue
  fi
  if cmp -s "$backup" "$file"; then
    printf 'MUTATION %s: the mutation changed nothing — the assert would be vacuous\n' "$task" >&2
    cp "$backup" "$file"
    fail=$((fail + 1))
    continue
  fi
  if bash tools/sensors/tests/sensor-selftest.sh --case "$case_name" >/dev/null 2>&1; then
    printf 'MUTATION %s: %s stayed green under the mutation (%s)\n' "$task" "$case_name" "$what" >&2
    cp "$backup" "$file"
    fail=$((fail + 1))
    continue
  fi
  cp "$backup" "$file"
  if ! bash tools/sensors/tests/sensor-selftest.sh --case "$case_name" >/dev/null 2>&1; then
    printf 'MUTATION %s: %s is red after the restore\n' "$task" "$case_name" >&2
    fail=$((fail + 1))
    continue
  fi
  printf 'MUTATION %s: %s red under the mutation, green after the restore — %s\n' "$task" "$case_name" "$what"
  pass=$((pass + 1))
done

printf '\nsensor-mutations: %d behaved, %d did not\n' "$pass" "$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
