#!/usr/bin/env bash
# The sensor tooling's shell cases: every case drives the real scripts against the fixture registry, the
# fixture sensors and the stub `gh` on PATH, so the whole lifecycle is exercised with no token and no
# network (design D9, D10).
#
# Sourced by `tools/sensors/tests/sensor-selftest.sh`, which provides the environment:
#   SENSORS_REPO_ROOT  the repository under test     SENSORS_ENGINE        tools/sensors
#   SENSORS_FIXTURES   tools/sensors/tests/fixtures        SENSORS_ISSUES_ENGINE tools/issues
#   SENSORS_TMP        a scratch directory           ISSUES_CORE_CLASSES   the compiled Java core
# and puts the stub `gh` first on PATH.
#
# A case runs in a subshell; it prints nothing on success and a reason on failure, exiting non-zero.
set -uo pipefail

SENSOR_CASES=(
  'guard#eachCheckHasItsOwnReason'
  'guard#refusesOffMain'
  'guard#refusesARowWithoutThresholdOrConsecutive'
  'guard#refusesARowWithoutAComparison'
  'guard#refusesACadenceTheEngineCannotRead'
  'guard#remoteIsConfigurable'
  'sensors#usesTheReservedNamespacesAndAddsNone'
  'Registry#everyRowIsComplete'
  'lib#rejectsAMalformedFinding'
  'lib#aCadenceItCannotReadIsNotADecision'
  'run#selectsOnlyDueRows'
  'run#unmeasuredSelectsTheRowsWithNoRecord'
  'run#anUnreadableCadenceIsNotASilentSkip'
  'run#aDelayedTickSelectsTheRowsItWasScheduledFor'
  'run#aSkippedTickLeavesItsRowsForTheNextTick'
  'run#theWindowDoesNotSelectThePreviousTicksRow'
  'run#rowsSelectsSeveralRows'
  'run#rowsRefusesAnUndeclaredId'
  'run#aDryRunWritesNothingToTheTracker'
  'run#errorPostsNothingAndFails'
  'run#errorIsNeverTreatedAsClear'
  'run#noBaselineFileWritten'
  'run#aClearWithNoIssueReachesTheRecord'
  'lib#theRecordIsNotACondition'
  'lib#aRowBoundIsACount'
  'lib#theRowReadCoversTheWholeSet'
  'lib#theRowsItemsAreNotOnlyTheNewestPage'
  'report#printsACountingLinePerRow'
  'report#anUnlistedCommentIsIgnored'
  'report#aGreenRowIsNotNever'
  'sensors#reportReddensOnANeverMeasuredRow'
  'sensors#reportStatesARowsAge'
  'report#aFiledRowIsReported'
  'report#aTrendIsBetweenOneCondition'
  'run#aFilingSetsTheBaseline'
  'update#commentPostsExactlyOnce'
  'update#commentRefusesOnPolicyFailure'
  'close#sensorScopeRefusesAForeignIssue'
  'close#sensorScopeAllowsItsOwnIssue'
  'reopen#refusesANotPlannedClosure'
  'reopen#neverWritesEligibility'
  'run#dispatchMatrix'
  'run#dispatchMatrixNotPlannedClosure'
  'create#sensorFingerprintIsTheAnchor'
  'run#aRowPastItsBoundFilesItsBoundAndOneSummary'
  'run#aRowUnderItsBoundFilesNoSummary'
  'run#aRowDeclaresItsOwnBound'
  'run#theSummaryClearsWhenTheRowIsBackUnderItsBound'
  'run#aSummaryClosedByAPersonIsNotReopened'
  'run#aSecondOverBoundRunListsWhatItDidNotFile'
  'run#aFailedCheckDoesNotClearTheSummary'
  'run#aFirstExerciseOnATickReportsInsteadOfFiling'
  'run#aDispatchedFirstExerciseRecordsItsMeasurement'
  'run#aConditionIsNotAnotherRowsDuplicate'
  'run#hysteresisBothDirections'
  'run#hysteresisCountersSurviveARestart'
  'run#escalatesPastKRecurrences'
  'run#anEscalationOnASettledIssueFilesANewItem'
  'run#aRefusedEscalationPastTheBoundFailsTheRun'
  'run#theFiledConditionIsOpenWorkOnTheNextTick'
  'run#aRowDeclaresItsOwnRecurrenceBound'
  'run#libosmscoutLagReadsThreeOutcomes'
  'run#escalationNeverSetsEligibility'
  'sensors#buildDurationRow'
  'sensors#buildDurationCoversThePipeline'
  'hotspot#ranksBySizeTimesChanges'
  'hotspot#theBoundIsAboveOneChangedFile'
  'hotspot#theChangeTreeIsNotAWatchPath'
  'sensors#packageSizeConsumesAnArtifact'
  'sensors#coverageRow'
  'sensors#sourceSizeRow'
  'sensors#sourceSizeSkipsTheChangeTree'
  'sensors#routedSectionSizeRow'
  'sensors#routedSectionSizeSkipsUnrouted'
  'sensors#entryDocumentSizeRow'
  'sensors#documentSizeRow'
  'sensors#normativePurityRow'
  'layers#aFigureInANormativeDocumentIsACondition'
  'layers#aWhyHeadingInANormativeDocumentIsACondition'
  'layers#aCommandThatIsTheRuleIsNotACondition'
  'sensors#metadataDriftRow'
  'sensors#metadataDriftClearsUnderItsOwnIdentity'
  'sensors#brokenMainFingerprintDistinguishesCauses'
  'sensors#twoDriftedItemsFileUnderTwoTitles'
  'sensors#twoOversizedFilesFileUnderTwoTitles'
  'sensors#twoFailingCasesFileUnderTwoTitles'
  'sensors#prConflictsOnlyOwnPRs'
  'sensors#brokenMainGreenReportsClear'
  'sensors#thePipelineConditionsReadTheForge'
  'sensors#aFailedScanIsItsOwnCondition'
  'sensors#aGreenScanClearsItsCondition'
  'sensors#aRecordedConditionParsesToItsObject'
  'sensors#prConflictsNothingReportsClear'
  'workflow#onlyTwoTriggers'
  'workflow#theReportIsGatedOnTheRecord'
  'workflow#theScanRecordIsFetchedBeforeItsRowRuns'
  'workflow#aRedRecordRunsNoRecordRow'
  'workflow#theTickDeclaresItsWindow'
  'sensors#engineNamesNoProjectValue'
  'sensors#theDocumentedCredentialCoversEveryDeclaredRow'
  'sensors#loopSpendRow'
  'sensors#loopSpendReportsItsAbsenceWithoutFilingOrClosing'
  'sensors#oneRuleIsOneCondition'
  'sensors#aConditionTitleNamesItsRule'
  'sensors#aShrinkingRuleKeepsItsItem'
  'sensors#aClearedRuleClosesItsItem'
  'sensors#severityIsNotTheIdentity'
  'sensors#theAnalysisRowsDeclareNoFilingCap'
  'sensors#aMultipliedKindSetIsListed'
  'workflow#theFindingsRecordIsFetchedBeforeItsRowsRun'
  'workflow#theFindingsReadinessIsReportedApart'
  'run#aFilingCarriesTheRowsType'
  'run#aRecordIssueCarriesTheRowsType'
  'packageExtent#aPackageOverItsBoundIsOneIssue'
  'packageCohesion#theLargestComponentShareIsTheMeasurement'
  'packageCohesion#aDeclarationKeywordIsNotATypeName'
  'packageCohesion#aRowBelowTheFileFloorReportsNothing'
  'flake#aCaseThatFlipsOnOneTreeIsReported'
  'sensors#aKeptBranchPastTheBoundIsARow'
  'sensors#aLandedBranchClosesItsRow'
  'sensors#aBranchNamingNoItemIsFiledAsUnattributed'
  'sensors#theAdvisoryWithARemedyIsABug'
  'sensors#theTrackedLevelIsOneItemPerPackage'
  'sensors#anAbsentVulnerabilityReportIsAThirdOutcome'
  'sensors#aPinPastItsBoundIsACondition'
  'Registry#everyDeclaredRowIsNamedByARowsList'
  'workflow#theInventoryIsScannedBeforeItsRowsRun'
)

sensor_cases() {
  printf '%s\n' "${SENSOR_CASES[@]}"
}

sensor_run_case() {
  case "$1" in
    'guard#eachCheckHasItsOwnReason') case_guard_eachCheckHasItsOwnReason ;;
    'guard#refusesOffMain') case_guard_refusesOffMain ;;
    'guard#refusesARowWithoutThresholdOrConsecutive') case_guard_refusesARowWithoutThresholdOrConsecutive ;;
    'guard#refusesARowWithoutAComparison') case_guard_refusesARowWithoutAComparison ;;
    'guard#refusesACadenceTheEngineCannotRead') case_guard_refusesACadenceTheEngineCannotRead ;;
    'guard#remoteIsConfigurable') case_guard_remoteIsConfigurable ;;
    'sensors#usesTheReservedNamespacesAndAddsNone') case_sensors_usesTheReservedNamespacesAndAddsNone ;;
    'Registry#everyRowIsComplete') case_registry_everyRowIsComplete ;;
    'lib#rejectsAMalformedFinding') case_lib_rejectsAMalformedFinding ;;
    'lib#aCadenceItCannotReadIsNotADecision') case_lib_aCadenceItCannotReadIsNotADecision ;;
    'run#selectsOnlyDueRows') case_run_selectsOnlyDueRows ;;
    'run#unmeasuredSelectsTheRowsWithNoRecord') case_run_unmeasuredSelectsTheRowsWithNoRecord ;;
    'run#anUnreadableCadenceIsNotASilentSkip') case_run_anUnreadableCadenceIsNotASilentSkip ;;
    'run#aDelayedTickSelectsTheRowsItWasScheduledFor') case_run_aDelayedTickSelectsTheRowsItWasScheduledFor ;;
    'run#aSkippedTickLeavesItsRowsForTheNextTick') case_run_aSkippedTickLeavesItsRowsForTheNextTick ;;
    'run#theWindowDoesNotSelectThePreviousTicksRow') case_run_theWindowDoesNotSelectThePreviousTicksRow ;;
    'run#rowsSelectsSeveralRows') case_run_rowsSelectsSeveralRows ;;
    'run#rowsRefusesAnUndeclaredId') case_run_rowsRefusesAnUndeclaredId ;;
    'run#aDryRunWritesNothingToTheTracker') case_run_aDryRunWritesNothingToTheTracker ;;
    'run#errorPostsNothingAndFails') case_run_errorPostsNothingAndFails ;;
    'run#errorIsNeverTreatedAsClear') case_run_errorIsNeverTreatedAsClear ;;
    'run#noBaselineFileWritten') case_run_noBaselineFileWritten ;;
    'run#aClearWithNoIssueReachesTheRecord') case_run_aClearWithNoIssueReachesTheRecord ;;
    'lib#theRecordIsNotACondition') case_lib_theRecordIsNotACondition ;;
    'lib#aRowBoundIsACount') case_lib_aRowBoundIsACount ;;
    'report#printsACountingLinePerRow') case_report_printsACountingLinePerRow ;;
    'report#anUnlistedCommentIsIgnored') case_report_anUnlistedCommentIsIgnored ;;
    'report#aGreenRowIsNotNever') case_report_aGreenRowIsNotNever ;;
    'sensors#reportReddensOnANeverMeasuredRow') case_sensors_reportReddensOnANeverMeasuredRow ;;
    'sensors#reportStatesARowsAge') case_sensors_reportStatesARowsAge ;;
    'report#aFiledRowIsReported') case_report_aFiledRowIsReported ;;
    'report#aTrendIsBetweenOneCondition') case_report_aTrendIsBetweenOneCondition ;;
    'run#aFilingSetsTheBaseline') case_run_aFilingSetsTheBaseline ;;
    'run#aFilingCarriesTheRowsType') case_run_aFilingCarriesTheRowsType ;;
    'run#aRecordIssueCarriesTheRowsType') case_run_aRecordIssueCarriesTheRowsType ;;
    'packageExtent#aPackageOverItsBoundIsOneIssue') case_packageExtent_aPackageOverItsBoundIsOneIssue ;;
    'packageCohesion#theLargestComponentShareIsTheMeasurement') case_packageCohesion_theLargestComponentShareIsTheMeasurement ;;
    'packageCohesion#aDeclarationKeywordIsNotATypeName') case_packageCohesion_aDeclarationKeywordIsNotATypeName ;;
    'packageCohesion#aRowBelowTheFileFloorReportsNothing') case_packageCohesion_aRowBelowTheFileFloorReportsNothing ;;
    'flake#aCaseThatFlipsOnOneTreeIsReported') case_flake_aCaseThatFlipsOnOneTreeIsReported ;;
    'update#commentPostsExactlyOnce') case_update_commentPostsExactlyOnce ;;
    'update#commentRefusesOnPolicyFailure') case_update_commentRefusesOnPolicyFailure ;;
    'close#sensorScopeRefusesAForeignIssue') case_close_sensorScopeRefusesAForeignIssue ;;
    'close#sensorScopeAllowsItsOwnIssue') case_close_sensorScopeAllowsItsOwnIssue ;;
    'reopen#refusesANotPlannedClosure') case_reopen_refusesANotPlannedClosure ;;
    'reopen#neverWritesEligibility') case_reopen_neverWritesEligibility ;;
    'run#dispatchMatrix') case_run_dispatchMatrix ;;
    'run#dispatchMatrixNotPlannedClosure') case_run_dispatchMatrixNotPlannedClosure ;;
    'create#sensorFingerprintIsTheAnchor') case_create_sensorFingerprintIsTheAnchor ;;
    'run#aRowPastItsBoundFilesItsBoundAndOneSummary') case_run_aRowPastItsBoundFilesItsBoundAndOneSummary ;;
    'run#aRowUnderItsBoundFilesNoSummary') case_run_aRowUnderItsBoundFilesNoSummary ;;
    'run#aRowDeclaresItsOwnBound') case_run_aRowDeclaresItsOwnBound ;;
    'run#theSummaryClearsWhenTheRowIsBackUnderItsBound') case_run_theSummaryClearsWhenTheRowIsBackUnderItsBound ;;
    'run#aSummaryClosedByAPersonIsNotReopened') case_run_aSummaryClosedByAPersonIsNotReopened ;;
    'run#aSecondOverBoundRunListsWhatItDidNotFile') case_run_aSecondOverBoundRunListsWhatItDidNotFile ;;
    'run#aFailedCheckDoesNotClearTheSummary') case_run_aFailedCheckDoesNotClearTheSummary ;;
    'run#aFirstExerciseOnATickReportsInsteadOfFiling') case_run_aFirstExerciseOnATickReportsInsteadOfFiling ;;
    'run#aDispatchedFirstExerciseRecordsItsMeasurement') case_run_aDispatchedFirstExerciseRecordsItsMeasurement ;;
    'run#aConditionIsNotAnotherRowsDuplicate') case_run_aConditionIsNotAnotherRowsDuplicate ;;
    'run#hysteresisBothDirections') case_run_hysteresisBothDirections ;;
    'run#hysteresisCountersSurviveARestart') case_run_hysteresisCountersSurviveARestart ;;
    'run#escalatesPastKRecurrences') case_run_escalatesPastKRecurrences ;;
    'run#anEscalationOnASettledIssueFilesANewItem') case_run_anEscalationOnASettledIssueFilesANewItem ;;
    'run#aRefusedEscalationPastTheBoundFailsTheRun') case_run_aRefusedEscalationPastTheBoundFailsTheRun ;;
    'run#theFiledConditionIsOpenWorkOnTheNextTick') case_run_theFiledConditionIsOpenWorkOnTheNextTick ;;
    'run#aRowDeclaresItsOwnRecurrenceBound') case_run_aRowDeclaresItsOwnRecurrenceBound ;;
    'run#libosmscoutLagReadsThreeOutcomes') case_run_libosmscoutLagReadsThreeOutcomes ;;
    'run#escalationNeverSetsEligibility') case_run_escalationNeverSetsEligibility ;;
    'sensors#buildDurationRow') case_sensors_buildDurationRow ;;
    'sensors#buildDurationCoversThePipeline') case_sensors_buildDurationCoversThePipeline ;;
    'hotspot#ranksBySizeTimesChanges') case_hotspot_ranksBySizeTimesChanges ;;
    'hotspot#theBoundIsAboveOneChangedFile') case_hotspot_theBoundIsAboveOneChangedFile ;;
    'hotspot#theChangeTreeIsNotAWatchPath') case_hotspot_theChangeTreeIsNotAWatchPath ;;
    'sensors#packageSizeConsumesAnArtifact') case_sensors_packageSizeConsumesAnArtifact ;;
    'sensors#coverageRow') case_sensors_coverageRow ;;
    'sensors#sourceSizeRow') case_sensors_sourceSizeRow ;;
    'sensors#sourceSizeSkipsTheChangeTree') case_sensors_sourceSizeSkipsTheChangeTree ;;
    'sensors#routedSectionSizeRow') case_sensors_routedSectionSizeRow ;;
    'sensors#routedSectionSizeSkipsUnrouted') case_sensors_routedSectionSizeSkipsUnrouted ;;
    'sensors#entryDocumentSizeRow') case_sensors_entryDocumentSizeRow ;;
    'sensors#documentSizeRow') case_sensors_documentSizeRow ;;
    'sensors#normativePurityRow') case_sensors_normativePurityRow ;;
    'layers#aFigureInANormativeDocumentIsACondition') case_layers_aFigureInANormativeDocumentIsACondition ;;
    'layers#aWhyHeadingInANormativeDocumentIsACondition') case_layers_aWhyHeadingInANormativeDocumentIsACondition ;;
    'layers#aCommandThatIsTheRuleIsNotACondition') case_layers_aCommandThatIsTheRuleIsNotACondition ;;
    'sensors#metadataDriftRow') case_sensors_metadataDriftRow ;;
    'sensors#metadataDriftClearsUnderItsOwnIdentity') case_sensors_metadataDriftClearsUnderItsOwnIdentity ;;
    'sensors#brokenMainFingerprintDistinguishesCauses') case_sensors_brokenMainFingerprintDistinguishesCauses ;;
    'sensors#twoDriftedItemsFileUnderTwoTitles') case_sensors_twoDriftedItemsFileUnderTwoTitles ;;
    'sensors#twoOversizedFilesFileUnderTwoTitles') case_sensors_twoOversizedFilesFileUnderTwoTitles ;;
    'sensors#twoFailingCasesFileUnderTwoTitles') case_sensors_twoFailingCasesFileUnderTwoTitles ;;
    'sensors#prConflictsOnlyOwnPRs') case_sensors_prConflictsOnlyOwnPRs ;;
    'sensors#brokenMainGreenReportsClear') case_sensors_brokenMainGreenReportsClear ;;
    'sensors#thePipelineConditionsReadTheForge') case_sensors_thePipelineConditionsReadTheForge ;;
    'sensors#aFailedScanIsItsOwnCondition') case_sensors_aFailedScanIsItsOwnCondition ;;
    'sensors#aGreenScanClearsItsCondition') case_sensors_aGreenScanClearsItsCondition ;;
    'sensors#aRecordedConditionParsesToItsObject') case_sensors_aRecordedConditionParsesToItsObject ;;
    'sensors#prConflictsNothingReportsClear') case_sensors_prConflictsNothingReportsClear ;;
    'workflow#onlyTwoTriggers') case_workflow_onlyTwoTriggers ;;
    'workflow#theReportIsGatedOnTheRecord') case_workflow_theReportIsGatedOnTheRecord ;;
    'workflow#theScanRecordIsFetchedBeforeItsRowRuns') case_workflow_theScanRecordIsFetchedBeforeItsRowRuns ;;
    'workflow#aRedRecordRunsNoRecordRow') case_workflow_aRedRecordRunsNoRecordRow ;;
    'workflow#theTickDeclaresItsWindow') case_workflow_theTickDeclaresItsWindow ;;
    'sensors#engineNamesNoProjectValue') case_sensors_engineNamesNoProjectValue ;;
    'sensors#theDocumentedCredentialCoversEveryDeclaredRow') case_sensors_theDocumentedCredentialCoversEveryDeclaredRow ;;
    'sensors#loopSpendRow') case_sensors_loopSpendRow ;;
    'sensors#loopSpendReportsItsAbsenceWithoutFilingOrClosing') case_sensors_loopSpendReportsItsAbsenceWithoutFilingOrClosing ;;
    'sensors#oneRuleIsOneCondition') case_sensors_oneRuleIsOneCondition ;;
    'sensors#aConditionTitleNamesItsRule') case_sensors_aConditionTitleNamesItsRule ;;
    'sensors#aShrinkingRuleKeepsItsItem') case_sensors_aShrinkingRuleKeepsItsItem ;;
    'sensors#aClearedRuleClosesItsItem') case_sensors_aClearedRuleClosesItsItem ;;
    'sensors#severityIsNotTheIdentity') case_sensors_severityIsNotTheIdentity ;;
    'sensors#theAnalysisRowsDeclareNoFilingCap') case_sensors_theAnalysisRowsDeclareNoFilingCap ;;
    'sensors#aMultipliedKindSetIsListed') case_sensors_aMultipliedKindSetIsListed ;;
    'workflow#theFindingsRecordIsFetchedBeforeItsRowsRun') case_workflow_theFindingsRecordIsFetchedBeforeItsRowsRun ;;
    'workflow#theFindingsReadinessIsReportedApart') case_workflow_theFindingsReadinessIsReportedApart ;;
    'lib#theRowReadCoversTheWholeSet') case_lib_theRowReadCoversTheWholeSet ;;
    'lib#theRowsItemsAreNotOnlyTheNewestPage') case_lib_theRowsItemsAreNotOnlyTheNewestPage ;;
    'sensors#aKeptBranchPastTheBoundIsARow') case_sensors_aKeptBranchPastTheBoundIsARow ;;
    'sensors#aLandedBranchClosesItsRow') case_sensors_aLandedBranchClosesItsRow ;;
    'sensors#aBranchNamingNoItemIsFiledAsUnattributed') case_sensors_aBranchNamingNoItemIsFiledAsUnattributed ;;
    'sensors#theAdvisoryWithARemedyIsABug') case_sensors_theAdvisoryWithARemedyIsABug ;;
    'sensors#theTrackedLevelIsOneItemPerPackage') case_sensors_theTrackedLevelIsOneItemPerPackage ;;
    'sensors#anAbsentVulnerabilityReportIsAThirdOutcome') case_sensors_anAbsentVulnerabilityReportIsAThirdOutcome ;;
    'sensors#aPinPastItsBoundIsACondition') case_sensors_aPinPastItsBoundIsACondition ;;
    'Registry#everyDeclaredRowIsNamedByARowsList') case_Registry_everyDeclaredRowIsNamedByARowsList ;;
    'workflow#theInventoryIsScannedBeforeItsRowsRun') case_workflow_theInventoryIsScannedBeforeItsRowsRun ;;
    *) printf 'no such shell case: %s\n' "$1" >&2; exit 2 ;;
  esac
}

# --------------------------------------------------------------------------- a kept branch

# A branch the base does not carry is a branch the run keeps, and its head's age is the number nobody read
# (issue #1429). The fixture commits on the branch 40 days ago: the condition is a count of days against the
# row's bound, and the row is the branch.
case_sensors_aKeptBranchPastTheBoundIsARow() {
  local dir out line
  dir=$(scratch)
  cd "$dir" || fail "cannot enter the fixture repository"
  git init -q -b main . >/dev/null 2>&1 || fail "cannot create the fixture repository"
  printf 'one\n' > kept.txt
  git_commit "$dir" one
  git checkout -q -b fix/issue-42-old-work >/dev/null 2>&1 || fail "cannot create the kept branch"
  printf 'two\n' >> kept.txt
  old="$(( $(date +%s) - 40 * 86400 ))"
  export GIT_AUTHOR_DATE="$old +0000" GIT_COMMITTER_DATE="$old +0000"
  git_commit "$dir" two || fail "cannot commit on the kept branch"
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
  git checkout -q main >/dev/null 2>&1 || fail "cannot return to the base"

  out=$(cd "$dir" && SENSORS_ROOT="$dir" SENSORS_THRESHOLD=30 SENSORS_NOW="$(date +%s)" SENSORS_CONDITIONS='[]' \
    bash "$SENSORS_ENGINE/conditions/stale-branch.sh" 2>&1)
  line=$(printf '%s\n' "$out" | grep -F '"branch":"fix/issue-42-old-work"' | head -1)
  assert_contains "$line" '"verdict":"violation"' "a kept branch past the bound is a condition: $out"
  assert_contains "$line" '"measurement":"40"' "the head's age is the measurement"
  assert_not_contains "$line" 'carries no item number' "the row names the item the branch does"
}

# The closure needs no person: the base now carries the branch's patch, so the row the branch filed closes
# at the next iteration, naming the reading that closed it (design D3).
case_sensors_aLandedBranchClosesItsRow() {
  local dir out line sha
  dir=$(scratch)
  cd "$dir" || fail "cannot enter the fixture repository"
  git init -q -b main . >/dev/null 2>&1 || fail "cannot create the fixture repository"
  printf 'one\n' > landed.txt
  git_commit "$dir" one
  git checkout -q -b fix/issue-43-landed >/dev/null 2>&1 || fail "cannot create the branch"
  printf 'two\n' >> landed.txt
  git_commit "$dir" two
  sha=$(git -C "$dir" rev-parse HEAD)
  git checkout -q main >/dev/null 2>&1 || fail "cannot return to the base"
  git -C "$dir" -c user.email=selftest@example.invalid -c user.name=selftest \
    cherry-pick "$sha" >/dev/null 2>&1 || fail "cannot land the branch's patch"

  out=$(cd "$dir" && SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1 SENSORS_NOW="$(date +%s)" \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"branch":"fix/issue-43-landed"}}]' \
    bash "$SENSORS_ENGINE/conditions/stale-branch.sh" 2>&1)
  line=$(printf '%s\n' "$out" | grep -F '"branch":"fix/issue-43-landed"' | head -1)
  assert_contains "$line" '"verdict":"clear"' "a landed branch closes its row: $out"
  assert_contains "$line" '"measurement":"landed"' "the closure names the reading that closed it"
}

# A branch nobody can attribute is the one worth reading (the decision recorded on issue #1429): it is filed
# naming that fact, never skipped — and the sensor is a reader, so the ref survives it.
case_sensors_aBranchNamingNoItemIsFiledAsUnattributed() {
  local dir out line
  dir=$(scratch)
  cd "$dir" || fail "cannot enter the fixture repository"
  git init -q -b main . >/dev/null 2>&1 || fail "cannot create the fixture repository"
  printf 'one\n' > hand.txt
  git_commit "$dir" one
  git checkout -q -b a-hand-branch >/dev/null 2>&1 || fail "cannot create the hand branch"
  printf 'two\n' >> hand.txt
  old="$(( $(date +%s) - 400 * 86400 ))"
  export GIT_AUTHOR_DATE="$old +0000" GIT_COMMITTER_DATE="$old +0000"
  git_commit "$dir" two || fail "cannot commit on the hand branch"
  unset GIT_AUTHOR_DATE GIT_COMMITTER_DATE
  git checkout -q main >/dev/null 2>&1 || fail "cannot return to the base"

  out=$(cd "$dir" && SENSORS_ROOT="$dir" SENSORS_THRESHOLD=30 SENSORS_NOW="$(date +%s)" SENSORS_CONDITIONS='[]' \
    bash "$SENSORS_ENGINE/conditions/stale-branch.sh" 2>&1)
  line=$(printf '%s\n' "$out" | grep -F '"branch":"a-hand-branch"' | head -1)
  assert_contains "$line" '"verdict":"violation"' "a branch naming no item is filed, never skipped: $out"
  assert_contains "$line" 'carries no item number' "the row says what it could not attribute"
  git -C "$dir" rev-parse --verify --quiet refs/heads/a-hand-branch >/dev/null \
    || fail "the sensor deleted the ref it read"
}

# --------------------------------------------------------------------------- helpers

fail() {
  printf '  %s\n' "$*" >&2
  exit 1
}

assert_eq() {
  [ "$1" = "$2" ] || fail "$3: expected '$1', got '$2'"
}

assert_contains() {
  case "$1" in
    *"$2"*) ;;
    *) fail "$3: '$2' not found in: $1" ;;
  esac
}

assert_not_contains() {
  case "$1" in
    *"$2"*) fail "$3: '$2' unexpectedly present in: $1" ;;
    *) ;;
  esac
}

assert_empty() {
  [ -z "$1" ] || fail "$2: expected nothing, got: $1"
}

assert_absent() { # <file>
  [ ! -e "$1" ] || fail "expected $1 not to exist"
}

scratch() { mktemp -d "$SENSORS_TMP/case.XXXXXX"; }

fixture() { printf '%s\n' "$SENSORS_FIXTURES/$1"; }

sensor_engine() { # <script> [args…] — the engine under test
  local script="$1"; shift
  bash "$SENSORS_ENGINE/$script" "$@"
}

issue_engine() { # <script> [args…] — the issue tooling the engine writes through
  local script="$1"; shift
  bash "$SENSORS_ISSUES_ENGINE/$script" "$@"
}

core_class() { # <Class> [args…] — the core the driver already compiled
  local class="$1"; shift
  java -cp "$ISSUES_CORE_CLASSES" "$class" "$@"
}

# The engine's own digest, so a fixture finding and the engine agree on an identity by construction.
fingerprint_of() {
  local json="{}" names
  while [ $# -ge 2 ]; do
    json=$(jq -c --arg k "$1" --arg v "$2" '. + {($k): $v}' <<< "$json")
    shift 2
  done
  names=$(jq -r 'keys[]' <<< "$json" | tr '\n' ' ')
  (
    # shellcheck source=tools/sensors/lib.sh
    source "$SENSORS_ENGINE/lib.sh"
    sensors_fingerprint "$json" "$names"
  )
}

# One finding in the contract's shape.
finding() { # <verdict> <measurement> <field> <value> [<field> <value>]…
  local verdict="$1" measurement="$2"
  shift 2
  local json="{}" names fingerprint
  while [ $# -ge 2 ]; do
    json=$(jq -c --arg k "$1" --arg v "$2" '. + {($k): $v}' <<< "$json")
    shift 2
  done
  names=$(jq -r 'keys[]' <<< "$json" | tr '\n' ' ')
  fingerprint=$(
    # shellcheck source=tools/sensors/lib.sh
    source "$SENSORS_ENGINE/lib.sh"
    sensors_fingerprint "$json" "$names"
  )
  jq -nc --argjson fields "$json" --arg fingerprint "$fingerprint" --arg verdict "$verdict" \
         --arg measurement "$measurement" \
    '$fields + {fingerprint: $fingerprint, verdict: $verdict, measurement: $measurement}'
}

# A scenario directory for the stub `gh`: the files a case changes, with everything else falling back to
# the issue tooling's base fixtures (an allowlisted login among them).
scenario() { # <name> → the path, created empty
  local dir="$SENSORS_FIXTURES/scenarios/$1"
  mkdir -p "$dir"
  printf '%s\n' "$dir"
}

issues_fixture() { # <scenario-dir> <issues-json>
  # The stub tracker answers the fields the real one does: `gh issue list --json` carries an item's type and
  # parent, and the metadata pass reads both to say whether a container's child carries a type (#911). A
  # fixture item carries the key with no type unless the case gives it one, so a fixture models a tracker whose
  # client can answer the axis without pretending any of these items is typed.
  printf '%s' "$2" |
    jq 'if type == "array" then map(if has("issueType") then . else . + {issueType: null} end) else . end' \
      > "$1/issues.json"
}

issue_record() { # <number> <state> <stateReason> <sensor-id> <body> [comments-json] [createdAt]
  local comments="${6:-[]}" createdAt="${7:-}"
  # `createdAt` is the instant a filing's own marker carries — the issue and its marker are one write, so the
  # issue's creation time is the marker's (issue #668). It is absent unless a case names it, so a reader that
  # needs it has to be given it.
  jq -nc --argjson number "$1" --arg state "$2" --arg reason "$3" --arg label "sensor/$4" \
         --arg body "$5" --argjson comments "$comments" --arg createdAt "$createdAt" \
    '{number: $number, title: "a fixture issue", state: $state, stateReason: $reason, body: $body, author: {login: "Framstag"}, labels: [{name: "class/bug"}, {name: "category/build-and-harness"}, {name: $label}], comments: $comments} + (if $createdAt == "" then {} else {createdAt: $createdAt} end)'
}

comment_record() { # <createdAt> <body>
  jq -nc --arg createdAt "$1" --arg body "$2" \
    '{createdAt: $createdAt, body: $body, author: {login: "Framstag"}}'
}

# The measurement marker the engine posts, as a fixture comment.
marker_comment() { # <createdAt> <sensor-id> <fingerprint> <verdict> <measurement>
  comment_record "$1" "<!-- sensor: $2 fingerprint=$3 verdict=$4 measurement=$5 baseline= -->"
}

# A throwaway project: the profile, the fixture registry and the fixture sensors, committed, with an
# `<remote>/main` that points at HEAD — the state the guard requires.
throwaway_project() { # [<registry-file>] [<remote>] → the path
  local registry="${1:-$(fixture registry.json)}" remote="${2:-origin}" dir
  dir=$(scratch)
  mkdir -p "$dir/tools/sensors/tests/fixtures/sensors"
  cp "$SENSORS_REPO_ROOT/tools/tooling.json" "$dir/tools/tooling.json"
  cp "$registry" "$dir/tools/sensors/sensors.json"
  cp "$(fixture sensors/emit.sh)" "$dir/tools/sensors/tests/fixtures/sensors/emit.sh"
  cp "$(fixture sensors/error.sh)" "$dir/tools/sensors/tests/fixtures/sensors/error.sh"
  chmod +x "$dir/tools/sensors/tests/fixtures/sensors/"*.sh
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the throwaway repository"
  git -C "$dir" add -A >/dev/null 2>&1 || fail "could not stage the throwaway repository"
  git -C "$dir" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm init >/dev/null 2>&1 ||
    fail "could not record the throwaway repository's first state"
  git -C "$dir" update-ref "refs/remotes/$remote/main" HEAD
  git -C "$dir" symbolic-ref "refs/remotes/$remote/HEAD" "refs/remotes/$remote/main"
  printf '%s\n' "$dir"
}

git_commit() { # <dir> <message>
  git -C "$1" add -A >/dev/null 2>&1
  git -C "$1" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm "$2" >/dev/null 2>&1
}

write_findings() { # <file> <finding…>
  local file="$1"; shift
  : > "$file"
  for line in "$@"; do
    printf '%s\n' "$line" >> "$file"
  done
  printf '%s\n' "$file"
}

# The number of recorded `gh` writes matching a pattern.
recorded() { # <log> <pattern>
  local count
  if [ ! -f "$1" ]; then
    printf '0\n'
    return 0
  fi
  count=$(grep -c -- "$2" "$1" 2>/dev/null)
  printf '%s\n' "${count:-0}"
}

# The issues a run created that are a row's record rather than a condition: the record's own title says so
# (issue #257), and a case has to tell the two apart now that a green row's clear files a record.
record_creates() { # <log>
  local count
  count=$(grep -- 'issue create' "$1" 2>/dev/null | tr -d '\\' | grep -c 'sensor record:' 2>/dev/null || true)
  printf '%s\n' "${count:-0}"
}

condition_creates() { # <log>
  local count
  count=$(grep -- 'issue create' "$1" 2>/dev/null | tr -d '\\' | grep -v 'sensor record:' \
    | grep -v 'filing-summary' | grep -c . 2>/dev/null || true)
  printf '%s\n' "${count:-0}"
}

# The titles a run's creates carried, one per line. The stub records each argument with its spaces escaped, so
# `log_text` unescapes them first and the title is then the text between `--title ` and the next flag.
create_titles() { # <log>
  log_text "$1" | grep -- 'issue create' | sed -n 's/^.*--title //p' | sed 's/ --\(body\|body-file\|label\).*$//'
}

# The creates a run made that are a row's filing summary rather than a condition: the summary's own marker says
# so, and a case has to tell the bound's worth of conditions from the one item that names the rest (issue #666).
summary_creates() { # <log>
  local count
  count=$(grep -- 'issue create' "$1" 2>/dev/null | tr -d '\\' | grep -c 'filing-summary' 2>/dev/null || true)
  printf '%s\n' "${count:-0}"
}

# The log's text without the shell quoting the stub applies when it records a write, so an assertion can
# name what a call carried without re-implementing `printf %q`'s choice of escaping.
log_text() { # <log>
  [ -f "$1" ] || return 0
  tr -d '\\' < "$1"
}

# The body a run last wrote: the stub `gh` keeps every `--body-file` it saw beside the log, because the
# writer's own temporary file is gone by the time a case inspects it.
last_body_content() { # <log>
  local dir="$1.bodies" latest
  [ -d "$dir" ] || return 0
  latest=$(ls "$dir" 2>/dev/null | sort -n | tail -1)
  [ -n "$latest" ] && cat "$dir/$latest"
}

# ----------------------------------------------------------------------------- 1. the guards

case_guard_eachCheckHasItsOwnReason() {
  local dir out status
  dir=$(throwaway_project)

  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "0" "$status" "a clean checkout on main passes every guard: $out"
  assert_contains "$out" "guard: on-main" "the on-main line is printed"
  assert_contains "$out" "guard: registry" "the registry line is printed"

  # 1. not on the project's main branch.
  git -C "$dir" checkout -q -b feature
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "4" "$status" "the off-main guard's own exit code"
  assert_contains "$out" "off-main" "the off-main reason"

  # 2. HEAD is not the remote main branch's commit — named by both commits.
  git -C "$dir" checkout -q main
  printf 'local work\n' >> "$dir/tools/tooling.json"
  git_commit "$dir" "local work"
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "5" "$status" "the ahead-of-origin guard's own exit code"
  assert_contains "$out" "head-is-not-origin" "the ahead-of-origin reason"
  assert_contains "$out" "$(git -C "$dir" rev-parse HEAD)" "the run's own commit is named"
  assert_contains "$out" "$(git -C "$dir" rev-parse refs/remotes/origin/main)" "the remote main commit is named"
  git -C "$dir" reset -q --hard refs/remotes/origin/main

  # 3. a dirty tree.
  printf 'uncommitted\n' > "$dir/stray.txt"
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "6" "$status" "the clean-tree guard's own exit code"
  assert_contains "$out" "dirty-tree" "the dirty-tree reason"
  rm -f "$dir/stray.txt"

  # 4. an identity outside the allowlist.
  local outsider
  outsider=$(scratch); printf 'outsider\n' > "$outsider/login.txt"
  out=$( (cd "$dir" && GH_STUB_DIR="$outsider" sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "7" "$status" "the identity guard's own exit code"
  assert_contains "$out" "author-not-allowlisted" "the identity reason"

  # 4b. the identity could not be read: a tracker that did not answer is not a refusal, so the guard reports the
  # outage and gives no verdict (issue #231, review round 2 — this was the ninth site of the class the change
  # closed, on the CI gate rather than on an item). The failure is the one `policy#preflightReportsAnUnreachableTracker`
  # records: the stub's socket-level failure on every `api user` call.
  local outage; outage=$(scratch); : > "$outage/count"
  out=$( (cd "$dir" && GH_STUB_DIR="$outage" GH_STUB_TRANSIENT_FAIL="api user" GH_STUB_TRANSIENT_TIMES=99 \
          GH_STUB_TRANSIENT_STATE="$outage/count" ISSUES_GH_RETRY_DELAYS="0 0 0" sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "75" "$status" "an unreachable tracker is not a policy refusal: $out"
  assert_contains "$out" "tracker-unreachable" "the guard names the outage"
  case "$out" in *author-not-allowlisted*) fail "an outage is still reported as the allowlist verdict: $out" ;; esac
  out=$( (cd "$dir" && GH_STUB_DIR="$outage" GH_STUB_TRANSIENT_FAIL="api user" GH_STUB_TRANSIENT_TIMES=99 \
          GH_STUB_TRANSIENT_STATE="$outage/count" ISSUES_GH_RETRY_DELAYS="0 0 0" sensor_engine guard.sh --json) 2>&1 ); status=$?
  # The JSON form is the first line; the refusal text follows it on the same stream, as every guard's does.
  assert_eq "unknown" "$(printf '%s\n' "$out" | head -1 | jq -r '.decision')" "no verdict is given when none could be established"
  assert_eq "tracker-unreachable" "$(printf '%s\n' "$out" | head -1 | jq -r '.reason')" "the reason a caller can branch on"

  # 5. an incomplete row.
  out=$( (cd "$dir" && sensor_engine guard.sh --registry "$(fixture registry-no-threshold.json)") 2>&1 ); status=$?
  assert_eq "9" "$status" "the registry guard's own exit code"
  assert_contains "$out" "row-missing-field: threshold" "the registry reason names the missing field"
}

case_guard_refusesOffMain() {
  local dir out status
  dir=$(throwaway_project)

  # A dispatch can select any ref, so the guard reads the ref and refuses before any write.
  out=$( (cd "$dir" && sensor_engine guard.sh --ref refs/heads/feature) 2>&1 ); status=$?
  assert_eq "4" "$status" "a dispatch against a branch is refused"
  assert_contains "$out" "refs/heads/feature" "the refused ref is named"
  assert_contains "$out" "refs/heads/main" "the expected ref is named"

  # A run whose HEAD is one commit ahead of origin/main cannot reach a write either.
  printf 'local\n' > "$dir/local.txt"
  git_commit "$dir" "local commit"
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "5" "$status" "a HEAD that is not origin/main is refused"
  assert_contains "$out" "$(git -C "$dir" rev-parse --short=12 HEAD)" "the run's commit is named"
  assert_contains "$out" "$(git -C "$dir" rev-parse --short=12 refs/remotes/origin/main)" "the remote commit is named"
}

case_guard_refusesARowWithoutThresholdOrConsecutive() {
  local dir out status
  dir=$(throwaway_project "$(fixture registry-no-threshold.json)")
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "9" "$status" "a row without a bound is refused"
  assert_contains "$out" "row-missing-field: threshold" "the missing bound is named"

  dir=$(throwaway_project "$(fixture registry-no-consecutive.json)")
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "9" "$status" "a row without a consecutive count is refused"
  assert_contains "$out" "row-missing-field: consecutive" "the missing count is named"
}

# A row's bound is only a bound when its direction is declared: `comparison` names the direction the threshold is
# read in, and a row that omits it ran with whichever default the reading script happened to hold, so a
# `below-floor` row fired while it was healthy and stayed silent while it was not. The registry's completeness
# check names the field, exactly as it names a missing threshold, and refuses a value outside the four the
# registry's own comment declares.
case_guard_refusesARowWithoutAComparison() {
  local dir out status
  dir=$(throwaway_project "$(fixture registry-no-comparison.json)")
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "9" "$status" "a row without a comparison is refused"
  assert_contains "$out" "row-missing-field: comparison" "the missing comparison is named"

  # A value outside the vocabulary is refused by name rather than read as one of the four. The mutated registry is
  # handed over by `--registry`, so the throwaway tree stays clean and the refusal is the registry's, not the tree's.
  dir=$(throwaway_project "$(fixture registry.json)")
  jq '.rows[0].comparison="below_flor"' "$(fixture registry.json)" > "$SENSORS_TMP/registry-comparison-typo.json"
  out=$( (cd "$dir" && sensor_engine guard.sh --registry "$SENSORS_TMP/registry-comparison-typo.json") 2>&1 ); status=$?
  assert_eq "9" "$status" "a comparison outside the vocabulary is refused"
  assert_contains "$out" "row-comparison-unknown: below_flor" "the refused value is named"
}

# A cadence the engine cannot read is a row that never runs. The completeness check counted five whitespace-separated
# fields and nothing else, so `0 3 * * mon` passed it and was then read field-by-field as a number: the run's
# selection answered "not due" on every tick, and the row measured nothing while the pipeline stayed green.
case_guard_refusesACadenceTheEngineCannotRead() {
  local dir out status
  dir=$(throwaway_project "$(fixture registry-unreadable-cron.json)")
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "9" "$status" "a cadence the engine cannot read is refused"
  assert_contains "$out" "row-cron-not-readable" "the row's cadence is named"

  # A cadence the engine does read — a plain minute, a list, a range, a step — is not refused.
  dir=$(throwaway_project "$(fixture registry.json)")
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "0" "$status" "a readable cadence is not refused: $out"
}

case_guard_remoteIsConfigurable() {
  local dir out status
  # A checkout whose remote is not named `origin`: the local shape, and the shape of a fork checkout.
  dir=$(throwaway_project "$(fixture registry.json)" upstream)

  # The default refuses, and the message carries the value to pass.
  out=$( (cd "$dir" && sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "5" "$status" "without the seam the guard refuses on a differently named remote"
  assert_contains "$out" "no-remote-main" "the refusal reason"
  assert_contains "$out" "refs exist for: upstream" "the refusal names the remote that does have a main ref"
  assert_contains "$out" "SENSORS_REMOTE" "the refusal names the seam"

  # …and the flag and the environment each make it pass, naming what it compared against.
  out=$( (cd "$dir" && sensor_engine guard.sh --remote upstream) 2>&1 ); status=$?
  assert_eq "0" "$status" "--remote resolves the comparison: $out"
  assert_contains "$out" "guard: head-is-remote-main upstream/main" "the resolved remote and branch are reported"

  out=$( (cd "$dir" && SENSORS_REMOTE=upstream sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "0" "$status" "SENSORS_REMOTE resolves the comparison: $out"

  # A remote whose HEAD was never resolved still names the branch from its own refs.
  git -C "$dir" symbolic-ref --delete "refs/remotes/upstream/HEAD" 2>/dev/null ||
    git -C "$dir" update-ref -d "refs/remotes/upstream/HEAD"
  out=$( (cd "$dir" && SENSORS_REMOTE=upstream sensor_engine guard.sh) 2>&1 ); status=$?
  assert_eq "0" "$status" "the branch is read from the remote's refs, not from its HEAD symref: $out"
  assert_contains "$out" "guard: head-is-remote-main upstream/main" "the branch is still main"
}

case_sensors_usesTheReservedNamespacesAndAddsNone() {
  local profile out status repo
  profile="$SENSORS_REPO_ROOT/tools/tooling.json"

  # The namespaces this change reads are the profile's: the source the checks file under, and the
  # namespace their own labels live in.
  assert_eq "true" "$(jq -r '.namespaces.source | index("ci") != null' "$profile")" "source/ci is declared"
  assert_eq "true" "$(jq -r '.namespaces | has("sensor")' "$profile")" "the sensor namespace is declared"
  # …and it adds no *value* to it: the registry is the one owner of this namespace's values, so a project
  # without that registry has no sensor labels rather than a second list to keep in step.
  assert_eq "0" "$(jq -r '.namespaces.sensor | length' "$profile")" "the profile keeps the namespace empty"
  assert_eq "sensor" "$(jq -r '.namespace' "$SENSORS_ENGINE/sensors.json")" "the registry names the namespace"

  # A label the registry does not declare is refused, never created.
  repo=$(scratch)
  out=$(printf '%s' "$(jq -nc '{title:"t",class:"bug",category:"build-and-harness",claim:"c",body:"b"}')" |
    (cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$SENSORS_FIXTURES" issue_engine create.sh --sensor fixture-nothing) 2>&1)
  status=$?
  assert_eq "3" "$status" "an undeclared check id is refused"
  assert_contains "$out" "label-opaque" "the refusal reason"
}

# ----------------------------------------------------------------------------- 2. the registry

case_registry_everyRowIsComplete() {
  local out
  out=$(cd "$SENSORS_REPO_ROOT" && jq -e . "$SENSORS_ENGINE/sensors.json" >/dev/null 2>&1; echo $?)
  assert_eq "0" "$out" "the registry is valid JSON"

  out=$(cd "$SENSORS_REPO_ROOT" && bash -c '
    # shellcheck source=tools/sensors/lib.sh
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_registry_problems' 2>&1)
  assert_empty "$out" "every row of the shipped registry is complete"

  # The check is load-bearing: a row with no bound is a problem, not a reporter.
  out=$(cd "$(throwaway_project "$(fixture registry-no-threshold.json)")" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_registry_problems' 2>&1)
  assert_contains "$out" "threshold" "an incomplete row is reported by name"

  # The state a row's record carries is the registry's, and a registry without it is refused by name.
  out=$(cd "$(throwaway_project "$(fixture registry-no-record.json)")" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_registry_problems' 2>&1)
  assert_contains "$out" "registry-record-status-missing" "a registry with no record state is reported by name"

  # The kind a row declares decides the tracker type its item carries, and the mapping is the registry's: a
  # class the mapping does not cover would file an untyped item, so it is refused by name before any filing.
  out=$(cd "$(throwaway_project "$(fixture registry-no-class-type.json)")" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_registry_problems' 2>&1)
  assert_contains "$out" "row-type-unmapped" "a class the type mapping does not cover is reported by name"

  # The type is the row's own where a person declared one, and its class's mapping otherwise.
  out=$(cd "$SENSORS_REPO_ROOT" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    printf "%s|%s|%s\n" \
      "$(sensors_row_type "{\"class\":\"bug\"}")" \
      "$(sensors_row_type "{\"class\":\"improvement\"}")" \
      "$(sensors_row_type "{\"class\":\"improvement\",\"type\":\"Feature\"}")"' 2>&1)
  assert_eq "Bug|Task|Feature" "$out" "a row's declared type wins over the class mapping"
}

case_lib_rejectsAMalformedFinding() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" \
    '{"measurement":"x","verdict":"violation"}' \
    "$(finding weird 7 case alpha | jq -c 'del(.fingerprint) + {fingerprint: ""}')")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "8" "$status" "a malformed finding fails the run"
  assert_contains "$out" "fingerprint(missing)" "the missing fingerprint is named"
  assert_contains "$out" "verdict=weird" "the verdict outside the three is named"
  assert_eq "0" "$(recorded "$log" 'gh issue')" "nothing is filed for a malformed finding"
}

# An expression the engine cannot read is not a "no". Read field-by-field as a number, `mon` became `0`, `7`
# never matched a `%w` day, `*/0` named no minute and `60` named an hour that exists in no clock — each answer was
# "not due", so the row was never selected and no run ever said so. The three readers now answer 2 (cannot tell)
# for every field they cannot read, and 0/1 for the ones they can.
case_lib_aCadenceItCannotReadIsNotADecision() {
  local epoch cron status
  epoch=$(date -u -d "2026-12-14T03:00:00Z" +%s)
  for cron in "0 3 * * mon" "0 3 * * MON-FRI" "60 3 * * *" "*/0 * * * *" "0 3 * * 7" "0 3 32 * *" "0 24 * * *"; do
    (source "$SENSORS_ENGINE/lib.sh"; sensors_cron_minute "$cron" "$epoch") >/dev/null 2>&1; status=$?
    assert_eq "2" "$status" "the cadence '${cron}' cannot be read"
    (source "$SENSORS_ENGINE/lib.sh"; sensors_cron_due "$cron" "$epoch" 60) >/dev/null 2>&1; status=$?
    assert_eq "2" "$status" "the window of '${cron}' cannot be decided"
    (source "$SENSORS_ENGINE/lib.sh"; sensors_cron_since "$cron" "$((epoch - 86400))" "$epoch") >/dev/null 2>&1; status=$?
    assert_eq "2" "$status" "the interval of '${cron}' cannot be decided"
  done
  # The shapes the engine reads still answer a decision rather than a refusal.
  for cron in "0 3 * * *" "*/15 * * * *" "0 3 * * 1-5" "0 3 1,15 * *" "0 3 * 1-12/3 *"; do
    (source "$SENSORS_ENGINE/lib.sh"; sensors_cron_minute "$cron" "$epoch") >/dev/null 2>&1; status=$?
    [ "$status" -ne 2 ] || fail "the cadence '${cron}' is readable but was answered as unreadable"
  done
}

case_run_selectsOnlyDueRows() {
  local dir findings out
  dir=$(scratch); issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --now 2026-10-17T03:00:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  assert_contains "$out" "fixture-emit" "the row whose cron matches 03:00 is selected"
  assert_not_contains "$out" "fixture-error" "the row whose cron does not match is not selected"
  # and no row whose command exits non-zero can have run: that row is the one the second clock selects
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --now 2026-10-17T04:00:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  assert_contains "$out" "fixture-error" "the second clock selects the second row"
  assert_not_contains "$out" "fixture-emit" "the first row is not selected by the second clock"
}

# The selector that spends a row's first exercise without waiting for its cadence minute (issue #1467): a
# dispatch that asked to write names `--unmeasured`, and the run selects every row with no measurement on
# record whatever its cron says, so one dispatch can spend the whole set instead of one dispatch per due
# minute.
case_run_unmeasuredSelectsTheRowsWithNoRecord() {
  local dir findings out status alpha_fp
  dir=$(scratch)
  alpha_fp=$(fingerprint_of case alpha)
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 31 OPEN "" fixture-emit \
      "$(printf 'a measured row\n<!-- fingerprint: %s -->' "$alpha_fp")" \
      "[$(marker_comment 2026-10-16T03:00:00Z fixture-emit "$alpha_fp" violation 9)]")" \
    '[$issue]')"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  # The clock matches neither row's cadence minute: the selector, not the cadence, must be what picks the row.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --unmeasured --now 2026-10-17T05:00:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "8" "$status" "the unmeasured row runs and the failing fixture sensor fails the run: $out"
  assert_contains "$out" "fixture-error:" "the row with no measurement on record is selected"
  assert_not_contains "$out" "fixture-emit:" "the row that carries a measurement is not selected"
}

# The schedule's tick is a minute, and GitHub may fire it minutes after that minute: the window a tick
# declares is what makes a late run the same tick rather than a silent no-op (issue #166).
# The selection used to fold "cannot tell" into "not due" (`|| continue`), so a row whose cadence the engine could
# not read was skipped, the run printed `no rows selected at …` and ended green — a bound that measures nothing,
# reported as a healthy run. The registry's own completeness check refuses such a row first; a direct run must not
# answer green either.
case_run_anUnreadableCadenceIsNotASilentSkip() {
  local dir findings out status
  dir=$(scratch); issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --now 2026-10-17T03:00:00Z --input "$findings" \
    --registry "$(fixture registry-unreadable-cron.json)" 2>&1); status=$?
  assert_eq "9" "$status" "a run whose row's cadence cannot be read refuses: $out"
  assert_contains "$out" "row-cron-not-readable" "the refusal names the row's cadence"
  assert_not_contains "$out" "no rows selected" "the run is not a green no-op"
}

case_run_aDelayedTickSelectsTheRowsItWasScheduledFor() {
  local dir findings out status
  dir=$(scratch); issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  # Seven minutes late, the 03:00 row is still the row this tick was scheduled for.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --within 30 --now 2026-10-17T03:07:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the delayed tick's run is green: $out"
  assert_contains "$out" "fixture-emit" "the row whose minute the tick missed is still selected"
  assert_not_contains "$out" "fixture-error" "a row whose minute is outside the window is not selected"

  # The punctual tick is unchanged whether or not it declares a window.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --within 30 --now 2026-10-17T03:00:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the punctual tick's run is green: $out"
  assert_contains "$out" "fixture-emit" "the punctual tick selects the row whose minute it is"

  # And the defect, kept as the reason the window exists: a caller that asks about one minute alone gets
  # the same green run and nothing measured when the tick is late.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --now 2026-10-17T03:07:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "an unwindowed late tick is green: $out"
  assert_contains "$out" "no rows selected" \
    "without a declared window a late tick measures nothing and says nothing was due"
}

# A tick GitHub skipped entirely leaves its minutes in the interval the next tick selects over, so the
# row whose cadence fell into the gap is measured by the next tick that runs, whatever the gap (issue #256).
case_run_aSkippedTickLeavesItsRowsForTheNextTick() {
  local dir findings out status
  dir=$(scratch); issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  # The previous tick started at 01:00 and the next one is at 04:00: the interval (01:00, 04:00] reaches
  # the 03:00 row that no tick in between measured.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --since 2026-10-17T01:00:00Z --now 2026-10-17T04:00:00Z --rows fixture-emit \
    --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the next tick's run is green: $out"
  assert_contains "$out" "fixture-emit" "the row whose minute fell into the gap is selected"

  # The previous tick's own minute is outside the interval: a row it measured is not measured again.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --since 2026-10-17T03:00:00Z --now 2026-10-17T04:00:00Z --rows fixture-emit \
    --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the next tick's run is green: $out"
  assert_not_contains "$out" "fixture-emit" "the row the previous tick's interval covered is not selected"
  assert_contains "$out" "no rows selected" "no row is selected from the previous tick's own minute"

  # The second row's own minute is in the interval: it is selected even though the first row's is not.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --since 2026-10-17T03:00:00Z --now 2026-10-17T04:00:00Z --rows fixture-error \
    --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_contains "$out" "fixture-error" "the row whose minute is the tick's own minute is selected"
}

# The window's bound is what keeps a late tick from measuring a row the previous tick already measured.
case_run_theWindowDoesNotSelectThePreviousTicksRow() {
  local dir findings out status
  dir=$(scratch); issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  # Thirty minutes wide and ending at the tick's own minute: 03:29 reaches back over the 03:00 row at the
  # window's far edge...
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --within 30 --now 2026-10-17T03:29:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the far edge of the window is green: $out"
  assert_contains "$out" "fixture-emit" "the window reaches the row whose minute is 29 minutes back"

  # ...and 03:30 — the next tick — does not, so a row's minute belongs to one tick's window, and a row
  # measured in the previous tick's run is not measured again by the next.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --within 30 --now 2026-10-17T03:30:00Z --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the next tick's run is green: $out"
  assert_contains "$out" "no rows selected" \
    "the next tick does not select the row the previous tick's window covered"

  # A window that is not a count of minutes is a declared bound that cannot be used, so it is refused
  # rather than silently narrowed to one minute — the silence that made a late tick a no-op.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --within 0 --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "2" "$status" "a window of no minutes is a usage refusal: $out"
  assert_contains "$out" "--within" "the refusal names the flag it cannot read"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --within half --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "2" "$status" "a window that is not a number is a usage refusal: $out"
}

case_run_rowsSelectsSeveralRows() {
  local dir findings out status
  dir=$(scratch); issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  # The list selects the candidates; each one's own cadence still decides whether it runs, so at 03:00 the
  # named row whose cron matches runs and the named row whose cron does not stays out.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --now 2026-10-17T03:00:00Z --input "$findings" \
    --rows fixture-emit,fixture-error --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the listed row that is due runs: $out"
  assert_contains "$out" "fixture-emit" "the first named row is selected"
  assert_not_contains "$out" "fixture-error" "a named row whose cadence is not due is not selected"

  # A row outside the list is not a candidate even when its own cadence is due — 04:00 is the second row's
  # minute, and nothing at all is selected because the list does not name it.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --due --now 2026-10-17T04:00:00Z --input "$findings" \
    --rows fixture-emit --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "a list none of whose rows is due selects nothing: $out"
  assert_contains "$out" "no rows selected" "the run says so instead of measuring a row it was not given"
  assert_not_contains "$out" "fixture-error" "the due row outside the list is not selected"

  # Repeating the flag builds the same list as the comma-separated form, and without --due every named row
  # is selected — including the fixture sensor that fails, which is how a case sees that it was attempted.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine run.sh --now 2026-10-17T09:00:00Z --input "$findings" \
    --rows fixture-emit --rows fixture-error --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "8" "$status" "the failing fixture sensor's error is the run's: $out"
  assert_contains "$out" "fixture-emit" "the first repeated --rows row was attempted"
  assert_contains "$out" "fixture-error" "the second repeated --rows row was attempted"
}

case_run_rowsRefusesAnUndeclaredId() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 1 case alpha)")

  # A list is a selection of declared rows: an id the registry does not declare is refused before any row
  # runs, so a pipeline step cannot ask for a check that does not exist and read the silence as a clear.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --rows fixture-emit,no-such-row --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "2" "$status" "an undeclared row id is a usage refusal: $out"
  assert_contains "$out" "no-such-row" "the refusal names the id it does not find"
  assert_contains "$out" "fixture-emit" "the refusal names the ids the registry does declare"
  assert_empty "$(cat "$log")" "nothing runs and nothing is written for an undeclared id"
}

case_run_aDryRunWritesNothingToTheTracker() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 9 case alpha)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "a dry run succeeds"
  assert_contains "$out" "dry-run: would file" "the intended write is printed"
  assert_eq "0" "$(recorded "$log" 'gh issue')" "a dry run writes nothing"
}

case_run_errorPostsNothingAndFails() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding error unreachable case alpha)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "8" "$status" "an error verdict fails the run"
  assert_contains "$out" "verdict=error" "the row's failure is reported"
  assert_eq "0" "$(recorded "$log" 'issue comment')" "nothing is commented"
  assert_eq "0" "$(recorded "$log" 'issue create')" "nothing is filed"
  assert_eq "0" "$(recorded "$log" 'issue close')" "nothing is closed"
}

case_run_errorIsNeverTreatedAsClear() {
  local dir log out status body
  dir=$(scratch); log="$dir/calls.log"; : > "$log"

  body="$(printf 'a fixture issue\n<!-- fingerprint: %s -->' "$(fingerprint_of case alpha)")"
  issues_fixture "$dir" "[$(issue_record 21 OPEN "" fixture-emit "$body")]"

  # An error: nothing is posted, and the run fails.
  local findings error_log
  error_log="$dir/error.log"; : > "$error_log"
  findings=$(write_findings "$dir/error.jsonl" "$(finding error unreachable case alpha)")
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$error_log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "8" "$status" "the error verdict fails the run"
  assert_contains "$out" "verdict=error" "the error is reported"
  assert_empty "$(cat "$error_log")" "an error writes nothing at all"

  # The same row, cleared: the outcomes differ, which is the whole reason the third verdict exists.
  findings=$(write_findings "$dir/clear.jsonl" "$(finding clear 1 case alpha)")
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "a clear verdict does not fail the run"
  assert_contains "$out" "verdict=clear" "the clear verdict is reported"
  [ "$(recorded "$log" 'gh issue')" -gt 0 ] || fail "a clear verdict records the measurement on the issue"
  assert_not_contains "$out" "verdict=error" "the two outcomes are distinguishable in the report"
}

case_run_noBaselineFileWritten() {
  local dir findings log out status dirty hits
  dir=$(throwaway_project)
  log="$dir/calls.log"; : > "$log"
  local input_dir
  input_dir=$(scratch)   # the case's own input, outside the repository under test
  findings=$(write_findings "$input_dir/findings.jsonl" "$(finding violation 9 case alpha)")
  issues_fixture "$dir" '[]'

  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    bash "$SENSORS_ENGINE/run.sh" --only fixture-emit --apply --input "$findings" 2>&1)
  status=$?
  assert_eq "0" "$status" "the apply run succeeds: $out"

  dirty=$(git -C "$dir" status --porcelain)
  # the findings fixture is the case's, so the run's own footprint is what is asserted: nothing new in the
  # work tree, no baseline, no state file
  assert_not_contains "$dirty" "baseline" "no baseline file is written"
  assert_not_contains "$dirty" "metrics" "no metrics file is written"

  # The engine's scripts, not this suite's own test code: the suite lives under `tools/sensors/tests/` and
  # names the rejected commands in its own checks, so a scan without the exclusion reads itself.
  hits=$(grep -rn 'git commit\|git add' "$SENSORS_ENGINE" --exclude-dir=tests 2>/dev/null || true)
  assert_empty "$hits" "the engine never records a change of its own"
  # The engine proper owns no side file: the measurement history is the tracker (design D8), and machine-local
  # state is nothing it may reach for. A row's *command* is the project's side of that seam and may read a path
  # this project declares — `build-duration` its timing record, `loop-spend` the loop's own archive — so this
  # half names the engine's scripts, while the baseline half below still covers every command in the directory.
  hits=$(grep -ln 'baseline\.json\|baseline\.tsv\|\.pi/' "$SENSORS_ENGINE/run.sh" "$SENSORS_ENGINE/lib.sh" \
    "$SENSORS_ENGINE/guard.sh" "$SENSORS_ENGINE/report.sh" 2>/dev/null || true)
  assert_empty "$hits" "the engine never names a side file"
  hits=$(grep -rln 'baseline\.json\|baseline\.tsv' "$SENSORS_ENGINE" --exclude-dir=tests 2>/dev/null || true)
  assert_empty "$hits" "no row's command keeps a baseline side file either"
}

# The clear that finds no condition issue is the defect issue #257 named: the run wrote nothing, so the
# report read the row as one that never ran. The verdict now reaches the tracker on the row's record issue.
case_run_aClearWithNoIssueReachesTheRecord() {
  local dir findings log out status filed
  dir=$(throwaway_project)
  log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 42 case alpha)")

  # A dry run decides and writes nothing: the record message goes to the log, never into the reported issue
  # number (the machine form's `issue` is a number or null).
  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    bash "$SENSORS_ENGINE/run.sh" --only fixture-emit --input "$findings" --json 2>&1)
  status=$?
  assert_eq "0" "$status" "the dry run succeeds: $out"
  assert_contains "$out" '"issue":null' "a dry run reports no issue number: $out"
  assert_not_contains "$out" '"issue":"dry-run' "the dry-run message is not the reported issue"
  assert_eq "0" "$(recorded "$log" 'gh issue')" "the dry run writes nothing"

  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    bash "$SENSORS_ENGINE/run.sh" --only fixture-emit --apply --input "$findings" 2>&1)
  status=$?
  assert_eq "0" "$status" "the apply run succeeds: $out"
  assert_contains "$out" "verdict=clear" "the green verdict is reported: $out"
  assert_eq "1" "$(recorded "$log" 'issue create')" "the clear files the row's record issue"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the measurement is recorded on the record"
  filed=$(grep -- 'issue create' "$log" | tail -1 | tr -d '\\')
  assert_contains "$filed" "sensor record: fixture-emit" "the record is named as the row's record"
  assert_contains "$filed" "sensor/fixture-emit" "the record carries the row's own label"
  assert_contains "$filed" "status/on-hold" "the registry's record state keeps it out of the queue"
  assert_not_contains "$filed" "agent/eligible" "a record is not authorising"

  # The record is found by its own marker, never by a fingerprint: a later run comments on it rather than
  # filing a second record.
  issues_fixture "$dir" "$(jq -nc \
    --argjson record "$(issue_record 90 OPEN "" fixture-emit \
      "$(printf 'the row record\n<!-- sensor-record: fixture-emit -->\n<!-- fingerprint: record-fixture-emit -->')" \
      '[]')" \
    '[$record]')"
  : > "$log"
  findings=$(write_findings "$dir/findings2.jsonl" "$(finding clear 43 case alpha)")
  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    bash "$SENSORS_ENGINE/run.sh" --only fixture-emit --apply --input "$findings" 2>&1)
  status=$?
  assert_eq "0" "$status" "the second apply run succeeds: $out"
  assert_eq "0" "$(recorded "$log" 'issue create')" "an existing record is not filed a second time"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the measurement joins the existing record"
  assert_contains "$(cat "$log")" "gh issue comment 90" "the measurement is posted on the record issue"

  # A clear whose condition issue is already closed is still a measurement: it joins the row's record, so a
  # row whose only issue is a long-closed condition does not go stale.
  local closed_fp
  closed_fp=$(fingerprint_of case beta)
  issues_fixture "$dir" "$(jq -nc \
    --argjson closed "$(issue_record 92 CLOSED COMPLETED fixture-emit \
      "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 1 -->' "$closed_fp")" '[]')" \
    '[$closed]')"
  : > "$log"
  findings=$(write_findings "$dir/findings3.jsonl" "$(finding clear 44 case beta)")
  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    bash "$SENSORS_ENGINE/run.sh" --only fixture-emit --apply --input "$findings" 2>&1)
  status=$?
  assert_eq "0" "$status" "the already-closed run succeeds: $out"
  assert_eq "0" "$(condition_creates "$log")" "an already-closed condition files no new condition"
  assert_eq "1" "$(record_creates "$log")" "the measurement reaches the row's record"
  assert_contains "$out" "already closed" "the run says the condition issue is closed"
}

# A record issue is not a condition: its marker is not a fingerprint, so no sensor may read it as a
# condition to clear (issue #257).
case_lib_theRecordIsNotACondition() {
  local out record condition
  record=$(jq -nc '{number: 9, state: "OPEN", body: "the row record\n<!-- fingerprint: record-fixture-emit -->\n<!-- sensor-record: fixture-emit -->", comments: []}')
  condition=$(jq -nc '{number: 8, state: "OPEN", body: "a condition\n<!-- condition: {\"path\":\"x\"} -->", comments: []}')
  out=$(cd "$SENSORS_REPO_ROOT" && SENSORS_COND_INPUT="[$record]" bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_conditions_json "$SENSORS_COND_INPUT"' 2>&1)
  assert_eq "[]" "$out" "the row's record is not a condition: $out"

  out=$(cd "$SENSORS_REPO_ROOT" && SENSORS_COND_INPUT="[$condition]" bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_conditions_json "$SENSORS_COND_INPUT"' 2>&1)
  assert_contains "$out" '"condition":{"path":"x"}' "a condition issue is still read as one: $out"
}

# A row may declare its own recurrence bound, and that bound is a count of at least one: a value that is not a count
# must be refused by name rather than compared as a number (issue #769, the row `libosmscout-lag` is the first to
# declare one).
case_lib_aRowBoundIsACount() {
  local dir registry out status
  dir=$(scratch)

  registry="$dir/k-zero.json"
  jq '.rows[0].k = 0' "$(fixture registry.json)" > "$registry"
  out=$(cd "$SENSORS_REPO_ROOT" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_registry_problems' _ "$registry" 2>&1)
  assert_contains "$out" "fixture-emit: row-k-not-a-count: 0" "a bound of zero is refused by name: $out"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$SENSORS_REPO_ROOT/tools/issues/tests/fixtures" \
    sensor_engine run.sh --only fixture-emit --registry "$registry" 2>&1)
  status=$?
  assert_eq "9" "$status" "a run of a row bound at zero refuses before it writes: $out"

  registry="$dir/k-not-a-count.json"
  jq '.rows[0].k = "many"' "$(fixture registry.json)" > "$registry"
  out=$(cd "$SENSORS_REPO_ROOT" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_registry_problems' _ "$registry" 2>&1)
  assert_contains "$out" "fixture-emit: row-k-not-a-count: many" "a bound that is not a count is refused by name: $out"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$SENSORS_REPO_ROOT/tools/issues/tests/fixtures" \
    sensor_engine run.sh --only fixture-emit --registry "$registry" 2>&1)
  status=$?
  assert_eq "9" "$status" "a run of a row whose bound is not a count refuses before it writes: $out"

  registry="$dir/k-valid.json"
  jq '.rows[0].k = 100' "$(fixture registry.json)" > "$registry"
  out=$(cd "$SENSORS_REPO_ROOT" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_registry_problems' _ "$registry" 2>&1)
  assert_empty "$out" "a row that declares a count of at least one is complete: $out"
}

# The row's own read is decided on the whole tracker, not on a window of its newest items (#1091): the condition
# list, the fingerprint lookup that says whether a return is the record or a second filing, and the refusal of a read
# the counted set cannot cover are all the same read. A 401-item fixture carries the row's label on its oldest item
# only — the newest 400 belong to another row — so the window alone decides whether this row sees its own item, and a
# row that cannot see it comments on nothing and files beside it instead.
case_lib_theRowReadCoversTheWholeSet() {
  local dir registry old_fp out status
  dir=$(scratch)
  registry=$(fixture registry.json)
  old_fp=$(fingerprint_of case alpha)
  issues_fixture "$dir" "$(jq -nc \
    --argjson old "$(issue_record 5 OPEN "" fixture-emit \
      "$(printf 'the row record\n<!-- fingerprint: %s -->' "$old_fp")" '[]' 2026-01-16T00:00:00Z)" \
    '([range(1;401) as $i
        | {number: (1000 + $i), title: "a fixture issue", state: "OPEN", stateReason: "",
           body: "a fixture body", author: {login: "Framstag"},
           labels: [{name: "class/bug"}, {name: "sensor/fixture-error"}], comments: [],
           createdAt: (1790000000 + $i | todate)}]
      + [$old])')"

  # The row's selection is its own label, so the one item it owns is the one older than the newest page.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_issues_of_row fixture-emit | jq -r "map(.number) | @csv"' _ "$registry" 2>&1)
  status=$?
  assert_eq "0" "$status" "the row's read succeeds: $out"
  assert_eq "5" "$out" "the condition list reaches the item older than the newest page: $out"

  # …and the marker lookup over the row's own issues finds the record the row would have commented on.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_issue_for_fingerprint "$(sensors_issues_of_row fixture-emit)" "$2" | jq -r ".number"' \
    _ "$registry" "$old_fp" 2>&1)
  assert_eq "5" "$out" "the fingerprint lookup reaches the record the row's read covered: $out"

  # A read the counted set cannot cover is refused, never reported as the row's set (#1093): the count answers short
  # of the tracker, so the window the read asks for fills and the read refuses.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_COUNT_LAG=300 bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_issues_of_row fixture-emit' _ "$registry" 2>&1)
  status=$?
  assert_eq "3" "$status" "an uncoverable set is a policy refusal: $out"
  assert_contains "$out" "issue-set-uncovered" "the refusal names the set the read could not cover: $out"
}

# The row's read is scoped by the row's own label and its window is that label's set (#1097): the counted set is what
# the label selects, one larger than itself, and the list is asked for at that width and scoped by the same label. A
# row that counted the tracker instead would ask the tracker for every issue it holds, per row and per run — and
# would call the tracker its selection, which the retraction of a read it could not cover then states out loud.
case_lib_theRowsItemsAreNotOnlyTheNewestPage() {
  local dir registry old_fp out status
  dir=$(scratch)
  registry=$(fixture registry.json)
  old_fp=$(fingerprint_of case alpha)
  # Two items carry the row's label and both are older than the newest page: the label selects them, the age of an
  # item does not, so a read whose window is the row's own set reaches them and one whose window is the tracker's
  # newest items does not.
  issues_fixture "$dir" "$(jq -nc \
    --argjson old "$(issue_record 5 OPEN "" fixture-emit \
      "$(printf 'the row record\n<!-- fingerprint: %s -->' "$old_fp")" '[]' 2026-01-16T00:00:00Z)" \
    --argjson second "$(issue_record 6 OPEN "" fixture-emit 'a second item' '[]' 2026-01-17T00:00:00Z)" \
    '([range(1;401) as $i
        | {number: (1000 + $i), title: "a fixture issue", state: "OPEN", stateReason: "",
           body: "a fixture body", author: {login: "Framstag"},
           labels: [{name: "class/bug"}, {name: "sensor/fixture-error"}], comments: [],
           createdAt: (1790000000 + $i | todate)}]
      + [$old, $second])')"

  # Both of the row's own items are returned, and the marker lookup then reaches the record among them.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_issues_of_row fixture-emit | jq -r "map(.number) | @csv"' _ "$registry" 2>&1)
  status=$?
  assert_eq "0" "$status" "the row's read succeeds: $out"
  assert_eq "5,6" "$out" "the row's own items are returned, oldest first: $out"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_issue_for_fingerprint "$(sensors_issues_of_row fixture-emit)" "$2" | jq -r ".number"' \
    _ "$registry" "$old_fp" 2>&1)
  assert_eq "5" "$out" "the fingerprint lookup reaches the row's oldest item: $out"

  # The counted set is the row's own: one item between the count and the read fills a window of the row's set, and
  # the refusal states the set it could not cover. A read over the tracker would state the tracker's 401 there, and
  # take the tracker for the row's selection.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_COUNT_LAG=1 bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve --registry "$1"
    sensors_issues_of_row fixture-emit' _ "$registry" 2>&1)
  status=$?
  assert_eq "3" "$status" "a set the read could not cover is a policy refusal: $out"
  assert_contains "$out" "the tracker reports 1 issue(s)" \
    "the counted set is the row's own, not the tracker's: $out"
}

case_report_printsACountingLinePerRow() {
  local dir out lines
  dir=$(scratch)
  local alpha_fp
  alpha_fp=$(fingerprint_of case alpha)
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 31 OPEN "" fixture-emit \
      "$(printf 'a fixture issue\n<!-- fingerprint: %s -->' "$alpha_fp")" \
      "[$(marker_comment 2026-10-16T03:00:00Z fixture-emit "$alpha_fp" violation 9),
        $(marker_comment 2026-10-17T03:00:00Z fixture-emit "$alpha_fp" violation 12)]")" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1)
  lines=$(printf '%s\n' "$out" | grep -c '^row=')
  [ "$lines" = "2" ] || fail "one counting line per registry row: got $lines from: $out"
  assert_contains "$out" "row=fixture-emit last=2026-10-17T03:00:00Z verdict=violation measurement=12 issue=#31 clear=0 violation=0 occurrences=1 trend=worse" \
    "the seven fields, with the trend against the issue's own previous number"
  assert_contains "$out" "row=fixture-error last=never" "a row with no measurement says so"
  assert_contains "$out" "stale row=fixture-error" "a row that has not fired is flagged"
}

# A measurement marker in a comment is only the row's record when an allowlisted author wrote it: an outsider's
# marker beside it is dropped before the report reads the row's own history.
case_report_anUnlistedCommentIsIgnored() {
  local dir out alpha_fp comments
  dir=$(scratch)
  alpha_fp=$(fingerprint_of case alpha)
  comments=$(jq -nc \
    --argjson allowed "$(marker_comment 2026-10-16T03:00:00Z fixture-emit "$alpha_fp" violation 9)" \
    --argjson outsider "$(jq -nc --arg b "<!-- sensor: fixture-emit fingerprint=$alpha_fp verdict=violation measurement=99 baseline= -->" \
      '{createdAt: "2026-10-17T03:00:00Z", body: $b, author: {login: "outsider"}}')" \
    '[$allowed, $outsider]')
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 31 OPEN "" fixture-emit \
      "$(printf 'a fixture issue\n<!-- fingerprint: %s -->' "$alpha_fp")" \
      "$comments")" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1)
  assert_contains "$out" "row=fixture-emit last=2026-10-16T03:00:00Z verdict=violation measurement=9" \
    "an unlisted marker is not read as the row's measurement"
  assert_not_contains "$out" "measurement=99" "and its number never enters the report"
}

# The report's own distinction (#257): a row whose measurements are on its record issue ran and was green,
# and must not read as one that never ran.
case_report_aGreenRowIsNotNever() {
  local dir out record_body
  dir=$(scratch)
  record_body=$(printf 'the row record\n<!-- sensor-record: fixture-emit -->\n<!-- fingerprint: record-fixture-emit -->\n<!-- occurrence: 0 -->')
  issues_fixture "$dir" "$(jq -nc \
    --argjson record "$(issue_record 41 OPEN "" fixture-emit "$record_body" \
      "[$(marker_comment 2026-10-17T03:00:00Z fixture-emit record-fixture-emit clear 128285406)]")" \
    '[$record]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1)
  assert_contains "$out" "row=fixture-emit last=2026-10-17T03:00:00Z verdict=clear measurement=128285406 issue=#41" \
    "a green row's record is read as a measurement: $out"
  assert_not_contains "$out" "row=fixture-emit last=never" "a row that ran is not reported as never"
  assert_not_contains "$out" "stale row=fixture-emit" "a row that ran green is not stale"
  assert_contains "$out" "row=fixture-error last=never" "a row with no measurement anywhere is still never"
  assert_contains "$out" "stale row=fixture-error" "and is still flagged: $out"
}

# A filing is a measurement too (#668): a check that files an item writes its marker into the issue's body, and
# a row whose newest event is a filing carries no comment at all. A report that reads comments only prints
# `last=never` on it — three minutes after that row filed 337 items (the item's own evidence) — and the baseline
# a later run is handed is empty for exactly the row that just produced the loudest event it can produce.
# A row nothing has measured is a bound that measures nothing, and the report that says so used to end zero: the
# line was printed and the pipeline stayed green, so no one was told (issue #1355). The report now ends with the
# stale status (10) when it printed one of those lines, and `--allow-stale` is the caller that wants the count alone.
case_sensors_reportReddensOnANeverMeasuredRow() {
  local dir out status record
  dir=$(scratch)
  record=$(printf 'the row record\n<!-- sensor-record: fixture-emit -->\n<!-- fingerprint: record-fixture-emit -->\n<!-- occurrence: 0 -->')
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 41 OPEN "" fixture-emit "$record" \
      "[$(marker_comment 2026-10-17T03:00:00Z fixture-emit record-fixture-emit clear 128285406)]")" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1); status=$?
  assert_eq "10" "$status" "a row with no measurement on record reddens the report: $out"
  assert_contains "$out" "stale row=fixture-error" "the never-measured row is named"
  assert_contains "$out" "stale row=fixture-error no measurement on record — the row has never run or never filed; a dispatch with --unmeasured --apply records its first measurement" \
    "the stale line names the dispatch that records the row's first measurement: $out"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --allow-stale --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1); status=$?
  assert_eq "0" "$status" "--allow-stale asks for the count alone, so the run is green: $out"
  assert_contains "$out" "stale row=fixture-error" "and the row is still named"

  # Both rows measured: no stale line and no stale status.
  dir=$(scratch)
  issues_fixture "$dir" "$(jq -nc \
    --argjson emit "$(issue_record 41 OPEN "" fixture-emit "$record" \
      "[$(marker_comment 2026-10-17T03:00:00Z fixture-emit record-fixture-emit clear 128285406)]")" \
    --argjson err "$(issue_record 42 OPEN "" fixture-error 'the row record' \
      "[$(marker_comment 2026-10-17T03:30:00Z fixture-error error-fixture-error clear 1)]")" \
    '[$emit, $err]')"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1); status=$?
  assert_eq "0" "$status" "a report in which every row measured is green: $out"
  assert_not_contains "$out" "stale row=" "and prints no stale line"
}

# The age half was dead: `sensors_age_days` subtracted a literal `2` where it meant its own second argument, so the
# age was negative, the `-ge --stale-days` test was false for every row and the one line that reports a scheduled
# trigger that stopped firing had never printed (issue #1355).
case_sensors_reportStatesARowsAge() {
  local dir out status record
  dir=$(scratch)
  record=$(printf 'the row record\n<!-- sensor-record: fixture-emit -->\n<!-- fingerprint: record-fixture-emit -->\n<!-- occurrence: 0 -->')
  # Exactly 90 days before --now, so the report's own arithmetic has one answer.
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 41 OPEN "" fixture-emit "$record" \
      "[$(marker_comment 2026-07-19T04:00:00Z fixture-emit record-fixture-emit clear 128285406)]")" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --stale-days 30 --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1); status=$?
  assert_contains "$out" "stale row=fixture-emit last measurement 90 days ago" "the age is the days since the newest measurement: $out"
  assert_eq "10" "$status" "a measurement past the stale days reddens the report"

  # The same row inside the bound is not stale.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --stale-days 365 --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1); status=$?
  assert_not_contains "$out" "stale row=fixture-emit" "a measurement inside the bound is not stale"
}

case_report_aFiledRowIsReported() {
  local dir out fp filed
  dir=$(scratch)
  fp=$(fingerprint_of case alpha)
  filed=$(printf 'a filed condition\n<!-- fingerprint: %s -->\n<!-- sensor: fixture-emit fingerprint=%s verdict=violation measurement=5757 baseline= -->' \
    "$fp" "$fp")

  # The newest event is the filing: the body's own marker, dated by the issue's `createdAt`, and no comment.
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 61 OPEN "" fixture-emit "$filed" '[]' 2026-10-26T08:20:00Z)" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-26T09:05:00Z 2>&1)
  assert_contains "$out" \
    "row=fixture-emit last=2026-10-26T08:20:00Z verdict=violation measurement=5757 issue=#61" \
    "a filing's own marker is the row's last measurement: $out"
  assert_not_contains "$out" "row=fixture-emit last=never" "a row that just filed is not reported as never"
  assert_not_contains "$out" "stale row=fixture-emit" "and is not flagged as one that never filed"

  # …and the two kinds are one timeline: a comment later than the filing is the newer marker, and the trend is
  # read against the filing's number.
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 61 OPEN "" fixture-emit "$filed" \
      "[$(marker_comment 2026-10-26T09:00:00Z fixture-emit "$fp" clear 512)]" 2026-10-26T08:20:00Z)" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-26T09:05:00Z 2>&1)
  assert_contains "$out" \
    "row=fixture-emit last=2026-10-26T09:00:00Z verdict=clear measurement=512 issue=#61" \
    "a comment after the filing is the newer marker: $out"
  assert_contains "$out" "trend=better" "the trend is read against the filing's number, so both kinds are one history: $out"
}

# The trend is drawn between one condition's own markers (#668). The report selects `previous` by the marker's
# fingerprint, so a record issue carrying two conditions' clears — its body names no fingerprint, each marker
# does — must not compare one condition against the other: a condition with no earlier marker of its own prints
# `trend=-` rather than a number drawn across conditions.
case_report_aTrendIsBetweenOneCondition() {
  local dir out record_body
  dir=$(scratch)
  record_body=$(printf 'the row record\n<!-- sensor-record: fixture-emit -->\n<!-- occurrence: 0 -->')
  issues_fixture "$dir" "$(jq -nc \
    --argjson record "$(issue_record 81 OPEN "" fixture-emit "$record_body" \
      "[$(marker_comment 2026-10-16T03:00:00Z fixture-emit aaaa1111 clear 900),
        $(marker_comment 2026-10-17T03:00:00Z fixture-emit bbbb2222 clear 512)]")" \
    '[$record]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" \
    sensor_engine report.sh --registry "$(fixture registry.json)" --now 2026-10-17T04:00:00Z 2>&1)
  assert_contains "$out" \
    "row=fixture-emit last=2026-10-17T03:00:00Z verdict=clear measurement=512 issue=#81 clear=0 violation=0 occurrences=0 trend=-" \
    "the newest marker the record carries is the row's last measurement, and a condition with no earlier marker of its own has no trend rather than one drawn against another condition: $out"
}

# The baseline is that same timeline (#668): after a row files, its newest marker is the filing's, in the issue's
# body — so the next run compares against that number rather than against nothing. The row is a
# `baseline-multiple` one (`package-size`): the comparison this case is about exists only there, because the
# duration row's bound is absolute (issue #778).
case_run_aFilingSetsTheBaseline() {
  local dir log out status package fp filed
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  package="$dir/record.apk"
  head -c 160000 /dev/zero | tr '\0' 'x' > "$package"
  fp=$(fingerprint_of artifact record.apk)
  filed=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- sensor: package-size fingerprint=%s verdict=violation measurement=100000 baseline= -->' \
    "$fp" "$fp")
  issues_fixture "$dir" "$(jq -nc \
    --argjson issue "$(issue_record 121 OPEN "" package-size "$filed" '[]' 2026-10-16T03:00:00Z)" \
    '[$issue]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only package-size --apply --input "$package" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_contains "$out" "verdict=violation" "a size past the filing's number is a violation"
  assert_contains "$(cat "$log")" "baseline=100000" "the baseline quoted is the number the filing's own marker carries"
}

# The item a check files carries the kind, area and type its row declares (#1070): the writer accepts a `type` in
# the finding and refuses a name the account does not declare, but the payload `sensors_file` built named seven
# fields and no type — so every condition a check filed arrived untyped however fully its row declared one.
case_run_aFilingCarriesTheRowsType() {
  local dir log log2 out out2 status status2 findings findings2 reg2
  dir=$(scratch); log="$dir/calls.log"; log2="$dir/calls-own-type.log"
  : > "$log"; : > "$log2"
  issues_fixture "$dir" '[]'

  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 9 case alpha)")
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "1" "$(recorded "$log" 'issue create')" "exactly one filing"
  # The kind, the area and the type arrive in one write: the type is the tracker's own field beside the labels and
  # not one more label of them (issue #1070).
  local filed
  filed=$(grep -- 'issue create' "$log" | tail -1)
  assert_contains "$filed" "--label class/bug" "the kind the row declares is the label its issue carries"
  assert_contains "$filed" "--label category/build-and-harness" "the area the row declares is its label"
  assert_contains "$filed" "--type Bug" "the kind the row declares is the type its issue carries"

  # A row that declares its own type files that one instead: an `improvement` is a `Task` or a `Feature` as a
  # person judges it, so the derivation never overrules the row.
  reg2="$dir/registry-own-type.json"
  jq '.rows |= map(if .id == "fixture-emit" then . + {type: "Feature"} else . end)' \
    "$(fixture registry.json)" > "$reg2"
  findings2=$(write_findings "$dir/findings-own-type.jsonl" "$(finding violation 8 case bravo)")
  out2=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log2" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings2" --registry "$reg2" 2>&1)
  status2=$?
  assert_eq "0" "$status2" "a row with its own type still files: $out2"
  assert_contains "$(cat "$log2")" "--type Feature" "the row's own type is the one its issue carries"
  assert_not_contains "$(cat "$log2")" "--type Bug" "the class's mapping never overrules the row"
}

# The row's record issue is this file's second payload site (#1071): the item a green row files on its first
# clear, held on `status` so no selector takes it. `sensors_file_record` assembled the same seven fields as the
# condition filing and no `type`, so the record arrived untyped after #1070 gave the condition filing one. It is
# reached by a path no condition filing takes — the created issue's number comes back from the writer's own
# stdout — so its case is its own rather than an assertion inside `run#aFilingCarriesTheRowsType`.
case_run_aRecordIssueCarriesTheRowsType() {
  local dir log findings out status filed
  dir=$(throwaway_project)
  log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 42 case alpha)")

  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    bash "$SENSORS_ENGINE/run.sh" --only fixture-emit --apply --input "$findings" 2>&1)
  status=$?
  assert_eq "0" "$status" "the apply run succeeds: $out"
  assert_eq "1" "$(record_creates "$log")" "the clear files the row's record issue"
  filed=$(grep -- 'issue create' "$log" | tail -1 | tr -d '\\')
  assert_contains "$filed" "sensor record: fixture-emit" "the write is the row's record, not a condition"
  assert_contains "$filed" "--type Bug" "the record carries the type its row declares"
}

# ----------------------------------------------------------------------------- 3. the three verbs

case_update_commentPostsExactlyOnce() {
  local dir log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 41 OPEN "" coverage 'a fixture body')]"
  printf '%s\n' 'the measurement, as the run recorded it' > "$dir/comment.md"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    issue_engine update.sh 41 --comment-file "$dir/comment.md" 2>&1)
  status=$?
  assert_eq "0" "$status" "the comment path succeeds: $out"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "exactly one comment is posted"
  assert_contains "$(cat "$log")" "$(printf '%q' 'the measurement, as the run recorded it')" "the file's body is the comment"
  assert_eq "0" "$(recorded "$log" 'issue create')" "nothing is filed"
  assert_eq "0" "$(recorded "$log" 'issue close')" "nothing is closed"
}

case_update_commentRefusesOnPolicyFailure() {
  local dir log out status outsider
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 41 OPEN "" coverage 'a fixture body')]"
  printf '%s\n' 'the measurement' > "$dir/comment.md"
  outsider=$(scratch); printf 'outsider\n' > "$outsider/login.txt"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$outsider" GH_STUB_RECORD="$log" \
    issue_engine update.sh 41 --comment-file "$dir/comment.md" 2>&1)
  status=$?
  assert_eq "3" "$status" "a run outside the allowlist is refused"
  assert_contains "$out" "author-not-allowlisted" "the refusal reason"
  assert_eq "0" "$(recorded "$log" 'gh issue')" "nothing is posted"
}

case_close_sensorScopeRefusesAForeignIssue() {
  local dir log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  # the issue belongs to another check
  issues_fixture "$dir" "[$(jq -nc --argjson issue "$(issue_record 51 OPEN "" broken-main 'body')" \
    '$issue | .labels = [{name: "class/bug"}, {name: "category/build-and-harness"}, {name: "sensor/broken-main"}]')]"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    issue_engine close.sh 51 --reason "the condition cleared" --evidence "1" --sensor coverage 2>&1)
  status=$?
  assert_eq "3" "$status" "a check may not close another check's issue"
  assert_contains "$out" "sensor-scope" "the refusal names the rule"
  assert_contains "$out" "sensor/coverage" "the refusal names the label it expected"
  assert_eq "0" "$(recorded "$log" 'gh issue')" "nothing is written"

  # An issue with no ownership label at all — a person's, or one imported from the previous backlog — is
  # outside every check's reach for the same reason.
  issues_fixture "$dir" "[$(jq -nc --argjson issue "$(issue_record 53 OPEN "" human 'body')" \
    '$issue | .labels = [{name: "class/bug"}, {name: "category/build-and-harness"}, {name: "source/human"}]')]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    issue_engine close.sh 53 --reason "the condition cleared" --evidence "1" --sensor coverage 2>&1)
  status=$?
  assert_eq "3" "$status" "a person's issue is out of reach"
  assert_contains "$out" "sensor-scope" "the refusal names the rule there too"
  assert_eq "0" "$(recorded "$log" 'gh issue')" "and nothing is written"
}

case_close_sensorScopeAllowsItsOwnIssue() {
  local dir log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 52 OPEN "" coverage 'body')]"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    issue_engine close.sh 52 --reason "the condition cleared" --evidence "1" --sensor coverage 2>&1)
  status=$?
  assert_eq "0" "$status" "a check closes its own issue: $out"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the evidence is posted first"
  assert_contains "$(cat "$log")" "issue close 52 --reason completed" "the closure is a completed fix"
  assert_eq "0" "$(recorded "$log" 'agent/eligible')" "no authorisation label is written"
}

case_reopen_refusesANotPlannedClosure() {
  local dir log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 61 CLOSED NOT_PLANNED coverage 'body')]"
  printf '%s\n' 'the returning measurement' > "$dir/measurement.md"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    issue_engine reopen.sh 61 --status open --measurement-file "$dir/measurement.md" 2>&1)
  status=$?
  assert_eq "3" "$status" "a person's decision is not reversed"
  assert_contains "$out" "closure-not-reopenable" "the refusal reason"
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "nothing is reopened"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the measurement is recorded as a comment"
}

case_reopen_neverWritesEligibility() {
  local dir log out status body
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  body=$(printf 'a fixture issue\n<!-- fingerprint: %s -->\n<!-- occurrence: 1 -->' "$(fingerprint_of case alpha)")
  issues_fixture "$dir" "[$(issue_record 62 CLOSED COMPLETED fixture-emit "$body")]"
  printf '%s\n' 'the returning measurement' > "$dir/measurement.md"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    issue_engine reopen.sh 62 --status open --measurement-file "$dir/measurement.md" 2>&1)
  status=$?
  assert_eq "0" "$status" "a completed closure is reopened: $out"
  assert_eq "1" "$(recorded "$log" 'issue reopen')" "the issue is reopened once"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the returning measurement is posted"
  assert_eq "0" "$(recorded "$log" 'agent/eligible')" "the authorisation label is never written"
  assert_contains "$(cat "$log")" "--add-label status/open" "the state returns to open"
  assert_contains "$(last_body_content "$log")" "<!-- occurrence: 2 -->" "the recurrence count is incremented in the issue"
}

case_run_dispatchMatrix() {
  local dir log out status body
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  # three conditions: one closed as fixed, one open, one never seen
  local closed_fp open_fp new_fp
  closed_fp=$(fingerprint_of case closed-case)
  open_fp=$(fingerprint_of case open-case)
  new_fp=$(fingerprint_of case new-case)
  issues_fixture "$dir" "$(jq -nc \
    --argjson closed "$(issue_record 71 CLOSED COMPLETED fixture-emit \
      "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 1 -->\n<!-- violation-run: 1 -->' "$closed_fp")" \
      "[$(marker_comment 2026-10-01T03:00:00Z fixture-emit "$closed_fp" violation 4)]")" \
    --argjson open "$(issue_record 72 OPEN "" fixture-emit \
      "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- violation-run: 0 -->' "$open_fp")" \
      "[$(marker_comment 2026-10-10T03:00:00Z fixture-emit "$open_fp" violation 5)]")" \
    '[$closed, $open]')"
  local findings
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 7 case closed-case)" \
    "$(finding violation 8 case open-case)" \
    "$(finding violation 9 case new-case)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "1" "$(recorded "$log" 'issue create')" "the new condition files one issue"
  assert_eq "1" "$(recorded "$log" 'issue reopen')" "the closed condition reopens its own issue"
  assert_contains "$(cat "$log")" "issue reopen 71" "the reopened issue is the one whose fingerprint matched"
  assert_contains "$(cat "$log")" "gh issue comment 72" "the open condition is annotated, not refiled"
  assert_contains "$out" "issue=72 action=annotated" "the report names the issue and the verb"
  assert_contains "$out" "issue=71 action=reopened" "the report names the reopened issue"
  assert_contains "$out" "issue=- action=filed" "the report names a filing that has no number yet"

  # The filed issue's own labels: the row's kind and area, the ownership label, the registry's fixed
  # values — and never the automation opt-in, because filing is not authorising.
  local filed
  filed=$(grep -- 'issue create' "$log" | tail -1)
  assert_contains "$filed" "class/bug" "the row's kind is used"
  assert_contains "$filed" "category/build-and-harness" "the row's area is used"
  assert_contains "$filed" "sensor/fixture-emit" "the ownership label is written with the issue"
  assert_contains "$filed" "source/ci" "the registry's source label is written"
  assert_not_contains "$filed" "agent/eligible" "a filed issue arrives unauthorised"
}

case_run_dispatchMatrixNotPlannedClosure() {
  local dir log out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  local fp
  fp=$(fingerprint_of case declined-case)
  issues_fixture "$dir" "[$(issue_record 73 CLOSED NOT_PLANNED fixture-emit \
    "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 1 -->\n<!-- violation-run: 1 -->' "$fp")" \
    "[$(marker_comment 2026-10-01T03:00:00Z fixture-emit "$fp" violation 4)]")]"
  local findings
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 5 case declined-case)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "a person's decision is not reversed by the runner"
  assert_contains "$(cat "$log")" "gh issue comment 73" "the measurement is recorded as a comment instead"
  assert_contains "$out" "closure is a person's decision" "the run says why it did not reopen"
}

case_create_sensorFingerprintIsTheAnchor() {
  local dir log out status finding_json
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  local existing_fp other_fp
  existing_fp=$(fingerprint_of case alpha)
  other_fp=$(fingerprint_of case beta)
  issues_fixture "$dir" "[$(issue_record 81 OPEN "" fixture-emit \
    "$(printf 'body\n<!-- fingerprint: %s -->' "$existing_fp")")]"

  finding_json=$(jq -nc --arg fingerprint "$existing_fp" '{title:"t",class:"bug",category:"build-and-harness",
    claim:"the same condition, reported again", fingerprint:$fingerprint, body:"b",
    labels:["class/bug","category/build-and-harness"]}')
  printf '%s' "$finding_json" > "$dir/finding.json"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    ISSUES_SENSOR_REGISTRY="$(fixture registry.json)" \
    issue_engine create.sh --sensor fixture-emit --finding "$dir/finding.json" 2>&1)
  status=$?
  assert_eq "4" "$status" "the same condition under one check is one issue"
  assert_contains "$out" "81" "the existing issue is named"
  assert_eq "0" "$(recorded "$log" 'issue create')" "nothing is filed"

  finding_json=$(jq -nc --arg fingerprint "$other_fp" '{title:"t",class:"bug",category:"build-and-harness",
    claim:"a different condition under the same check", fingerprint:$fingerprint, body:"b",
    labels:["class/bug","category/build-and-harness"]}')
  printf '%s' "$finding_json" > "$dir/finding.json"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    ISSUES_SENSOR_REGISTRY="$(fixture registry.json)" \
    issue_engine create.sh --sensor fixture-emit --finding "$dir/finding.json" 2>&1)
  status=$?
  assert_eq "0" "$status" "a second cause is a second issue: $out"
  assert_eq "1" "$(recorded "$log" 'issue create')" "exactly one filing"
  assert_contains "$(cat "$log")" "sensor/fixture-emit" "the ownership label is written with the issue"
  assert_contains "$(cat "$log")" "occurrence" "the recurrence count starts in the body record"
}

# ----------------------------------------------------------------------------- 3b. the filing bound

# Nothing bounded how many items one run of one row could file (issue #666): a mis-fitted bound wrote 337 items
# from one row in 36 minutes, because the violation path files every condition whose fingerprint the tracker does
# not already carry. These seven cases pin the bound, the one item that names the rest, a row's own override,
# the summary's clearing.

case_run_aRowPastItsBoundFilesItsBoundAndOneSummary() {
  local dir findings log out status text summary
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  # One condition already has an open issue: annotating it is not a filing, so it does not spend the bound.
  issues_fixture "$dir" "[$(issue_record 91 OPEN "" fixture-emit \
    "$(printf 'an open condition\n<!-- fingerprint: %s -->' "$(fingerprint_of case alpha)")")]"
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 900 case alpha)" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)" \
    "$(finding violation 600 case delta)" \
    "$(finding violation 500 case echo)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "a run past the row's bound still succeeds: $out"
  # The registry declares 2 for every row: the open condition is annotated, two conditions are filed, and the
  # two the run did not file leave as one summary — so the run writes three items, not five.
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the condition that already has an issue is annotated"
  assert_eq "2" "$(condition_creates "$log")" "the bound's worth of conditions is filed"
  assert_eq "1" "$(summary_creates "$log")" "the conditions the run did not file leave as one summary"
  assert_eq "3" "$(recorded "$log" 'issue create')" "one run writes the bound plus one item, not one per condition"
  # The report still names every condition it did not file, so the run stays honest about what it measured.
  assert_contains "$out" "not filed" "each condition the run did not file is reported"
  assert_contains "$(log_text "$log")" "2 conditions not filed" "the summary's title names the count"
  # The summary carries the conditions the run did not file, in the order the check reported them (its own rank),
  # and nothing about the ones the bound allowed.
  summary=$(grep -- 'issue create' "$log" | tr -d '\\' | grep -F 'filing-summary' | tail -1)
  assert_contains "$summary" "case=delta" "the summary names a condition it did not file"
  assert_contains "$summary" "case=echo" "and the other one"
  assert_not_contains "$summary" "case=bravo" "a condition the bound allowed is not listed"
  assert_not_contains "$summary" "case=alpha" "nor the condition that had an issue already"
  # The summary is not a condition of the check's: its identity is the engine's, so the sensors that read the
  # row's conditions never see it, and it carries no measurement marker that a report would read as the row's.
  assert_contains "$summary" "filing-summary:" "the summary carries the engine's own marker"
  assert_not_contains "$summary" "verdict=" "the summary carries no measurement marker"
}

case_run_aRowUnderItsBoundFilesNoSummary() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "2" "$(condition_creates "$log")" "every condition the run reported is filed"
  assert_eq "0" "$(summary_creates "$log")" "nothing was left over, so there is nothing to summarise"
  assert_eq "2" "$(recorded "$log" 'issue create')" "the run writes one item per condition and nothing else"
  assert_not_contains "$out" "not filed" "no condition is reported as not filed"
}

case_run_aRowDeclaresItsOwnBound() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 900 case alpha)" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)" \
    "$(finding violation 600 case delta)" \
    "$(finding violation 500 case echo)")

  # The registry declares 2 and this row declares 3, so the row's own value is what bounds it.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-own-bound --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "3" "$(condition_creates "$log")" "the row's own bound is what bounds it"
  assert_eq "1" "$(summary_creates "$log")" "the two it left over still leave as one summary"
  assert_eq "4" "$(recorded "$log" 'issue create')" "one run writes the row's bound plus one item"
  assert_contains "$(log_text "$log")" "2 conditions not filed" "the summary names what the row's bound left over"

  # A bound that is not a count is refused by name rather than read as "no bound": a row that may file nothing
  # has no way to report a condition at all.
  out=$(cd "$(throwaway_project "$(fixture registry-bounded.json)")" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    sensors_registry_problems' 2>&1)
  assert_contains "$out" "row-max-filings-not-a-count: 0" "a bound of zero is refused by name"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-no-filings --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "9" "$status" "a run of that row refuses before it writes"
  assert_contains "$out" "row-incomplete" "the refusal names the row's own check"
}

case_run_theSummaryClearsWhenTheRowIsBackUnderItsBound() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  # A previous run left a summary open; this run's bound is not reached, so there is nothing it did not file.
  issues_fixture "$dir" "[$(issue_record 93 OPEN "" fixture-emit \
    "$(printf 'the conditions a previous run did not file\n<!-- filing-summary: fixture-emit -->')")]"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 800 case bravo)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "1" "$(condition_creates "$log")" "the condition the run reported is filed as its own item"
  assert_eq "0" "$(summary_creates "$log")" "no second summary is filed"
  assert_eq "1" "$(recorded "$log" 'issue close')" "the open summary closes"
  assert_contains "$(cat "$log")" "issue close 93" "the summary issue is the one closed"
  assert_contains "$out" "issue=93 action=closed" "the report says what it closed and why"
}

# The summary is a check's own item, so the rule that a check never reverses a person's decision governs it too: a
# closure that is not a completed fix is recorded on the item and never reopened, and the report says which
# (issue #666).
case_run_aSummaryClosedByAPersonIsNotReopened() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 94 CLOSED NOT_PLANNED fixture-emit \
    "$(printf 'the conditions a previous run did not file\n<!-- filing-summary: fixture-emit -->')")]"
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 900 case alpha)" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds without touching the closure: $out"
  assert_eq "2" "$(condition_creates "$log")" "the bound's worth of conditions is still filed"
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "a person's closure is not reopened"
  assert_eq "1" "$(recorded "$log" 'issue comment 94')" "the overflow is recorded on the closed item instead"
  assert_contains "$out" "closure is a person's decision" "the report says why it did not reopen"
}

# A row that stays over its bound reports each run's overflow on the one item: the identities are that run's, not the
# ones the filing named, so they have to reach the tracker with the comment (issue #666).
case_run_aSecondOverBoundRunListsWhatItDidNotFile() {
  local dir findings log out status unfiled
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 95 OPEN "" fixture-emit \
    "$(printf 'the conditions a previous run did not file\n<!-- filing-summary: fixture-emit -->')")]"
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 900 case alpha)" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "2" "$(condition_creates "$log")" "the bound's worth of conditions is filed"
  assert_eq "0" "$(summary_creates "$log")" "one row owns one summary, however often it overruns"
  assert_eq "1" "$(recorded "$log" 'issue comment 95')" "this run's overflow is recorded on the summary"
  unfiled=$(fingerprint_of case charlie)
  assert_contains "$(log_text "$log")" "identity $unfiled measured 700" \
    "the comment names the condition this run did not file"
  assert_contains "$out" "issue=95 action=annotated" "the report says the summary was annotated"
}

# Failing is not clearing, on the summary too: a run whose finding failed to determine anything measured no count of its
# own overflow, so it closes nothing (issue #666).
case_run_aFailedCheckDoesNotClearTheSummary() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 96 OPEN "" fixture-emit \
    "$(printf 'the conditions a previous run did not file\n<!-- filing-summary: fixture-emit -->')")]"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding error error-unreadable case alpha)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry-bounded.json)" 2>&1)
  status=$?
  assert_eq "8" "$status" "a finding that determined nothing fails the run: $out"
  assert_eq "0" "$(recorded "$log" 'issue close')" "the summary is not closed by a failed check"
  assert_eq "0" "$(recorded "$log" 'issue comment')" "and nothing is recorded on it either"
  assert_not_contains "$out" "action=closed" "the report claims no closure"
}

# A row's *first* exercise is the one run whose blast radius nobody has seen: the report prints
# `stale row=<id> no measurement on record` for exactly this state, so the unattended tick reports the count it
# would file and writes nothing, and the first exercise is spent by a dispatch that asked to write (issue #667).
case_run_aFirstExerciseOnATickReportsInsteadOfFiling() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  # No issue carries a measurement marker, so this row has never measured — the state `report.sh` calls stale.
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 900 case alpha)" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    SENSORS_TRIGGER=schedule sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "a reported first exercise is not a failed run: $out"
  assert_eq "0" "$(condition_creates "$log")" "the tick files no condition on a row with no measurement on record"
  assert_eq "0" "$(recorded "$log" 'issue create')" "and files no record issue and no summary either"
  assert_eq "0" "$(recorded "$log" 'issue comment')" "nor does it annotate anything"
  assert_contains "$out" "first exercise: row=fixture-emit findings=3" "the run reports the count it would have filed"
  assert_contains "$out" "action=not filed (first exercise" "each finding is reported as not filed"
}

# The acknowledgement half of the same rule: a dispatch that asked to write is a person's run, so it records the
# first measurement and every later run compares against it — a gate that ignored the trigger would starve the row.
case_run_aDispatchedFirstExerciseRecordsItsMeasurement() {
  local dir findings log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 900 case alpha)" \
    "$(finding violation 800 case bravo)" \
    "$(finding violation 700 case charlie)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    SENSORS_TRIGGER=workflow_dispatch sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "an acknowledged first exercise succeeds: $out"
  assert_eq "3" "$(condition_creates "$log")" "a dispatch that asked to write records the row's first exercise"
  assert_not_contains "$out" "first exercise" "no row is held back by a dispatch that asked to write"
}

# A condition's identity is scoped by the row that owns it (design D7): two rows may declare the same fingerprint
# fields and name the same values (package-extent/package-blob share `(module, package)`; pr-open-count and
# ci-red-rate share `scope`), and the row-scoped read only ever shows a row its own items. A writer that matched
# the digest across the whole tracker refused the second row's filing as a duplicate its own reader had never
# shown it — and the run reported the filing anyway, leaving the row unmeasured.
case_run_aConditionIsNotAnotherRowsDuplicate() {
  local dir log findings out status fp
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 9 case alpha)")
  fp=$(fingerprint_of case alpha)
  issues_fixture "$dir" "[$(issue_record 97 OPEN '' fixture-error \
    "$(printf 'the other row condition\n<!-- fingerprint: %s -->' "$fp")")]"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" \
    --registry "$(fixture registry.json)" 2>&1)
  status=$?
  assert_eq "0" "$status" "the row's filing succeeds: $out"
  assert_eq "1" "$(condition_creates "$log")" \
    "another row's same-fingerprint item does not refuse the filing as a duplicate"
  assert_contains "$(grep -- 'issue create' "$log" | tail -1)" "--label sensor/fixture-emit" \
    "the new item belongs to the row that reported the condition"
  assert_contains "$out" "action=filed" "the run reports the filing"
}

# ----------------------------------------------------------------------------- 4. the lifecycle

case_run_hysteresisBothDirections() {
  local dir log out status body findings
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- clear-run: 0 -->\n<!-- violation-run: 0 -->' \
    "$(fingerprint_of case alpha)")
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 3 case alpha)")

  # one clear run is not a clearance
  issues_fixture "$dir" "[$(issue_record 91 OPEN "" fixture-emit "$body")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue close')" "one clear run does not close"
  assert_contains "$out" "hysteresis" "the run says why it did not close"
  assert_contains "$(last_body_content "$log")" "<!-- clear-run: 1 -->" "the clear run is counted on the issue"

  # the second consecutive clear does — the counter comes from the issue, not from the process
  log="$dir/calls2.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 91 OPEN "" fixture-emit "$(last_body_content "$dir/calls.log")")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "1" "$(recorded "$log" 'issue close')" "the second consecutive clear closes"
  assert_contains "$(cat "$log")" "--reason completed" "the closure is a completed fix"

  # the violation direction is symmetric: one violation does not reopen, two do
  log="$dir/calls3.log"; : > "$log"
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 1 -->\n<!-- violation-run: 0 -->' \
    "$(fingerprint_of case alpha)")
  issues_fixture "$dir" "[$(issue_record 91 CLOSED COMPLETED fixture-emit "$body")]"
  findings=$(write_findings "$dir/violation.jsonl" "$(finding violation 4 case alpha)")
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "one violation does not reopen"
  assert_contains "$(last_body_content "$log")" "<!-- violation-run: 1 -->" "the violation run is counted"

  log="$dir/calls4.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 91 CLOSED COMPLETED fixture-emit "$(last_body_content "$dir/calls3.log")")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "1" "$(recorded "$log" 'issue reopen')" "the second consecutive violation reopens"
  assert_contains "$out" "reopened" "the run reports the reopen"

  # an alternating sequence churns nothing: the counter that is not accumulating is reset
  log="$dir/calls5.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 92 OPEN "" fixture-emit \
    "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- clear-run: 1 -->\n<!-- violation-run: 0 -->' "$(fingerprint_of case alpha)")")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue close')" "an alternating sequence closes nothing"
  assert_contains "$(last_body_content "$log")" "<!-- clear-run: 0 -->" "the clear count is reset by a violation"
}

case_run_hysteresisCountersSurviveARestart() {
  local dir log out first second
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  local fp
  fp=$(fingerprint_of case alpha)
  local findings
  findings=$(write_findings "$dir/findings.jsonl" "$(finding clear 3 case alpha)")

  # run 1: the issue carries no counter yet, so this is the first clear run
  issues_fixture "$dir" "[$(issue_record 93 OPEN "" fixture-emit "$(printf 'body\n<!-- fingerprint: %s -->' "$fp")")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  first=$(last_body_content "$log")
  assert_contains "$first" "<!-- clear-run: 1 -->" "the first run counts one clear"

  # run 2: a fresh process, the counter read from the issue
  log="$dir/calls2.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 93 OPEN "" fixture-emit "$first")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  second=$(last_body_content "$log")
  assert_contains "$second" "<!-- clear-run: 2 -->" "the second run continues from the issue's own count"
}

case_run_escalatesPastKRecurrences() {
  local dir log out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  local fp
  fp=$(fingerprint_of case alpha)
  local body findings
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 3 -->\n<!-- violation-run: 0 -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 95 CLOSED COMPLETED fixture-emit "$body")]"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 5 case alpha)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "past the recurrence bound nothing is reopened"
  assert_contains "$(cat "$log")" "--add-label agent/needs-decision" "the escalation marks the issue as awaiting a decision"
  assert_contains "$(cat "$log")" "--add-label status/on-hold" "the escalation puts the item on hold"
  assert_contains "$out" "escalated" "the run reports the escalation"

  # and a further recurrence does not reopen either
  log="$dir/calls2.log"; : > "$log"
  issues_fixture "$dir" "[$(issue_record 95 CLOSED COMPLETED fixture-emit \
    "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 4 -->\n<!-- violation-run: 0 -->' "$fp")")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "no fourth reopen happens"
}

# An escalation lands on the issue the condition's fingerprint identifies, and that issue is usually the one
# whose fix did not hold: closed with the profile's settled state, which a routine write may not displace. The
# escalation's label pair is refused there, and the condition returned after a fix that did not hold is a new
# fact — so it is filed as a new item instead of being reported as an escalation the writer never made (issue
# #780). The fixture is a closed `fixed-by` issue, the shape a returned condition lands on in the tracker.
case_run_anEscalationOnASettledIssueFilesANewItem() {
  local dir log out fp body findings
  dir=$(throwaway_project)
  log="$dir/calls.log"; : > "$log"
  fp=$(fingerprint_of case alpha)
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 3 -->\n<!-- violation-run: 0 -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 98 CLOSED COMPLETED fixture-emit "$body" \
    | jq -c '.labels += [{name: "status/fixed-by"}]')]"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 5 case alpha)")

  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue edit')" "the escalation does not displace a settled state"
  assert_eq "1" "$(condition_creates "$log")" "the returned condition is filed as a new item: $out"
  assert_eq "1" "$(recorded "$log" "$fp")" "the new item carries the condition's own fingerprint"
  assert_contains "$out" "action=filed" \
    "the run reports the item it filed, not an escalation the tooling refused: $out"
  assert_eq "0" "$(grep -c 'action=escalated' <<< "$out")" \
    "the refused escalation is not reported as written: $out"
}

# A refused escalation spends the same filing bound as any other filing, and a bound already spent leaves it
# nowhere to write: the run fails so the tick is red, rather than filing the condition under an item the run
# would have had to invent or reporting an escalation the writer refused (issue #780).
case_run_aRefusedEscalationPastTheBoundFailsTheRun() {
  local dir log out fp body findings status
  dir=$(throwaway_project "$(fixture registry-bounded.json)")
  log="$dir/calls.log"; : > "$log"
  fp=$(fingerprint_of case alpha)
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 3 -->\n<!-- violation-run: 0 -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 98 CLOSED COMPLETED fixture-emit "$body" \
    | jq -c '.labels += [{name: "status/fixed-by"}]')]"
  # The registry's bound is two, and these two conditions have no issue: filing them spends it before the
  # settled escalation is met.
  findings=$(write_findings "$dir/findings.jsonl" \
    "$(finding violation 5 case bravo)" \
    "$(finding violation 4 case charlie)" \
    "$(finding violation 5 case alpha)")

  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" 2>&1)
  status=$?
  assert_eq "8" "$status" "a refused escalation with no bound left fails the run: $out"
  assert_eq "2" "$(condition_creates "$log")" "the two conditions the bound allowed are filed"
  assert_eq "0" "$(summary_creates "$log")" "a failed run writes no summary"
  assert_eq "0" "$(recorded "$log" 'issue edit')" "the settled item is untouched"
  assert_contains "$out" "leaves the condition unrecorded" "the failure names the condition nothing recorded"
  assert_eq "0" "$(grep -c 'action=escalated' <<< "$out")" "no refused escalation is reported as written"
}

# The filing is only worth the write if the next tick meets it as ordinary work: `sensors_issue_for_fingerprint`
# takes the first item the tracker lists for the fingerprint, and `gh issue list` answers newest first, so the
# returned condition annotates the item that was filed for it instead of filing the duplicate again — and the
# settled item keeps its state, because nothing is written to it (issue #780).
case_run_theFiledConditionIsOpenWorkOnTheNextTick() {
  local dir log out fp body open findings
  dir=$(throwaway_project)
  log="$dir/calls.log"; : > "$log"
  fp=$(fingerprint_of case alpha)
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 3 -->\n<!-- violation-run: 0 -->' "$fp")
  open=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- violation-run: 0 -->' "$fp")
  # The tracker as the next tick finds it: the item the refused escalation filed (#99, open, newest first) and
  # the settled item that carries the same fingerprint (#98).
  issues_fixture "$dir" "[
    $(issue_record 99 OPEN "" fixture-emit "$open" | jq -c '.createdAt = "2026-11-05T08:10:00Z"'),
    $(issue_record 98 CLOSED COMPLETED fixture-emit "$body" \
      | jq -c '.labels += [{name: "status/fixed-by"}] | .createdAt = "2026-11-01T09:18:00Z"')
  ]"
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 5 case alpha)")

  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" 2>&1)
  assert_eq "0" "$(condition_creates "$log")" \
    "the returned condition files no second duplicate while its own item is open: $out"
  assert_eq "1" "$(recorded "$log" 'issue comment')" "the returned condition is recorded on the open item"
  assert_eq "1" "$(recorded "$log" 'issue edit 99')" "the open item carries the record the annotation needs"
  assert_eq "0" "$(recorded "$log" 'issue edit 98')" "the settled item is still untouched"
  assert_contains "$out" "annotated (still open)" "the next tick reads the filed item as open work: $out"
}

# A row's own `k` is the bound that decides when reopening stops: the engine already reads it
# (`tools/sensors/run.sh:509`), and until this case nothing exercised it. The fixture registry declares five, so an
# item at occurrence three is still work and one at occurrence five has reached the bound and escalates.
case_run_aRowDeclaresItsOwnRecurrenceBound() {
  local dir log out fp findings body
  dir=$(throwaway_project "$(fixture registry-row-bound.json)")
  log="$dir/calls.log"; : > "$log"
  fp=$(fingerprint_of case alpha)
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 5 case alpha)")

  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 3 -->\n<!-- violation-run: 0 -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 97 CLOSED COMPLETED fixture-recurrence "$body")]"
  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-recurrence --apply --input "$findings" 2>&1)
  assert_eq "1" "$(recorded "$log" 'issue reopen')" "below the row's own bound the item is reopened: $out"
  assert_contains "$out" "action=reopened" "the run reports the reopen"

  log="$dir/calls2.log"; : > "$log"
  body=$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 5 -->\n<!-- violation-run: 0 -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 97 CLOSED COMPLETED fixture-recurrence "$body")]"
  out=$(cd "$dir" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-recurrence --apply --input "$findings" 2>&1)
  assert_eq "0" "$(recorded "$log" 'issue reopen')" "at the row's own bound nothing is reopened: $out"
  assert_contains "$(cat "$log")" "--add-label agent/needs-decision" "the row's own bound decides the escalation"
  assert_contains "$out" "action=escalated" "the run reports the escalation"
}

# The lag row's three outcomes, offline: a stub `curl` first on PATH answers the comparison request, so the
# measurement's own reading of the pin and of upstream's answer is exercised without a network. A count is a
# violation, zero is a clear, and an answer the server refused (403, 404, 500) is the third outcome — never a
# clear, and never a tracker write.
case_run_libosmscoutLagReadsThreeOutcomes() {
  local dir log stub out status code
  dir=$(scratch); log="$dir/calls.log"; : > "$log"; stub="$dir/bin"
  mkdir -p "$stub"
  cp "$(fixture curl)" "$stub/curl"
  chmod +x "$stub/curl"

  issues_fixture "$dir" '[]'
  out=$(cd "$SENSORS_REPO_ROOT" && PATH="$stub:$PATH" GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    CURL_STUB_STATUS=200 \
    CURL_STUB_BODY='{"ahead_by":40,"commits":[{"sha":"9fd3a1e62aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"}]}' \
    sensor_engine run.sh --only libosmscout-lag --apply 2>&1)
  status=$?
  assert_eq "0" "$status" "a readable comparison answers a verdict: $out"
  assert_contains "$out" "verdict=violation measurement=40" "a count upstream carries is the condition"
  assert_eq "1" "$(condition_creates "$log")" "a drift files one condition"

  issues_fixture "$dir" '[]'; : > "$log"
  out=$(cd "$SENSORS_REPO_ROOT" && PATH="$stub:$PATH" GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    CURL_STUB_STATUS=200 CURL_STUB_BODY='{"ahead_by":0,"commits":[]}' \
    sensor_engine run.sh --only libosmscout-lag --apply 2>&1)
  status=$?
  assert_eq "0" "$status" "a zero answer is a clear: $out"
  assert_contains "$out" "verdict=clear measurement=0" "nothing upstream carries is the clear"
  assert_eq "0" "$(condition_creates "$log")" "a clear files no condition"

  for code in 403 404 500; do
    issues_fixture "$dir" '[]'; : > "$log"
    out=$(cd "$SENSORS_REPO_ROOT" && PATH="$stub:$PATH" GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
      CURL_STUB_STATUS="$code" CURL_STUB_BODY='{"message":"not this answer"}' \
      sensor_engine run.sh --only libosmscout-lag --apply 2>&1)
    status=$?
    assert_eq "8" "$status" "HTTP $code is a failed check, not a clear: $out"
    assert_contains "$out" "verdict=error measurement=error-" "HTTP $code carries the error reason as its measurement"
    assert_eq "0" "$(condition_creates "$log")" "HTTP $code writes no condition"
    assert_eq "0" "$(record_creates "$log")" "HTTP $code writes no record"
  done

  issues_fixture "$dir" '[]'; : > "$log"
  out=$(cd "$SENSORS_REPO_ROOT" && PATH="$stub:$PATH" GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    CURL_STUB_EXIT=6 sensor_engine run.sh --only libosmscout-lag --apply 2>&1)
  status=$?
  assert_eq "8" "$status" "a request that did not complete is a failed check, not a clear: $out"
  assert_contains "$out" "verdict=error measurement=error-upstream-unreachable" \
    "the transport's failure carries its own reason"
  assert_eq "0" "$(condition_creates "$log")" "a failed request writes no condition"
}

case_run_escalationNeverSetsEligibility() {
  local dir log out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  local fp
  fp=$(fingerprint_of case alpha)
  issues_fixture "$dir" "[$(issue_record 96 CLOSED COMPLETED fixture-emit \
    "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 3 -->' "$fp")")]"
  # A filed item carries the registry's `.labels.status` (`sensors.json`), and `issue_record` writes none, so
  # the state is added here the way a real item has it — otherwise the state half of this write is invisible to
  # the case, which is exactly how an add-only escalation stayed green.
  jq '.[0].labels += [{name: "status/open"}]' "$dir/issues.json" > "$dir/with-state.json" &&
    mv "$dir/with-state.json" "$dir/issues.json"
  local findings
  findings=$(write_findings "$dir/findings.jsonl" "$(finding violation 5 case alpha)")

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only fixture-emit --apply --input "$findings" --registry "$(fixture registry.json)" 2>&1)
  assert_eq "0" "$(recorded "$log" 'agent/eligible')" "an escalation authorises no work"
  local labels
  labels=$(grep -oE -- '--(add|remove)-label [^ ]*' "$log" | sort -u)
  # The escalation sets the state the registry declares *and* takes the item's own state off in the same edit,
  # so the escalated item carries one `status/*` label and not two (`fix-status-label-replacement`, I16).
  assert_eq "$(printf '%s\n' "--add-label agent/needs-decision" "--add-label status/on-hold" \
    "--remove-label status/open")" "$labels" \
    "the escalation's label write is the two the registry declares, and it replaces the state the item had"
}

# ----------------------------------------------------------------------------- 5. the metric rows

case_sensors_buildDurationRow() {
  local dir log out status record fp
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  record="$dir/job-timings.json"

  # A pipeline inside the row's ceiling: the run measures the longest job's wall time and reports a clear, and a
  # clear with no condition issue reaches the tracker on the row's record — it is not a condition issue, so
  # nothing a person has to read as a defect is filed.
  jq -nc '{workflow: "build.yml", commit: "abc1234", runId: 4242, jobs: [
    {name: "Build debug APK (all ABIs)", conclusion: "success",
     startedAt: "2026-10-17T03:00:00Z", completedAt: "2026-10-17T03:50:10Z", durationMs: 3010000,
     steps: [{name: "Install vcpkg dependencies", conclusion: "success", durationMs: 103000},
             {name: "Build debug APK", conclusion: "success", durationMs: 623000}]},
    {name: "Offline gates", conclusion: "success", durationMs: 1416000, steps: []}]}' > "$record"
  issues_fixture "$dir" '[]'
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only build-duration --apply --input "$record" 2>&1)
  status=$?
  assert_eq "0" "$status" "the first run succeeds: $out"
  assert_contains "$out" "measurement=3010000" "the measurement is the longest job's wall time, not the shorter one's"
  assert_eq "0" "$(condition_creates "$log")" "a pipeline inside the ceiling is no condition issue"
  assert_eq "1" "$(record_creates "$log")" "the clear is kept on the row's record"

  # The same job past the ceiling, with an open condition carrying its identity: the run annotates that condition
  # and posts the number it measured, so the bound is the row's and the posting is the row's measurement.
  log="$dir/calls2.log"; : > "$log"
  fp=$(fingerprint_of job "Build debug APK (all ABIs)")
  issues_fixture "$dir" "[$(issue_record 101 OPEN "" build-duration \
    "$(printf 'body\n<!-- fingerprint: %s -->' "$fp")" \
    "[$(marker_comment 2026-10-16T03:00:00Z build-duration "$fp" violation 6540000)]")]"
  jq -c '.jobs[0].durationMs = 6540000' "$record" > "$record.next" && mv "$record.next" "$record"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only build-duration --apply --input "$record" 2>&1)
  status=$?
  assert_eq "0" "$status" "the second run succeeds: $out"
  assert_contains "$out" "verdict=violation" "a job past the absolute ceiling is a violation"
  assert_contains "$out" "action=annotated (still open)" "the open condition of that job is annotated, not filed again"
  assert_contains "$(cat "$log")" "6540000" "the measurement is posted"
}

# The row's measurement is the pipeline's wall time, not one Gradle invocation's (issue #778): the record the
# checks' fetcher writes (`tools/fetch-build-inputs.sh --jobs-record`, read from the build run's own
# `actions/runs/<id>/jobs`) carries every job of the build workflow and every step's wall time. A step outside
# Gradle that doubles then moves the job past the row's absolute ceiling while every Gradle step stays flat.
case_sensors_buildDurationCoversThePipeline() {
  local dir log out status record healthy healthy_out fp
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  record="$dir/job-timings.json"
  # The item's own figures: `Build debug APK` 46m50s–50m10s healthy against 1h49m–2h06m regressed, every Gradle
  # step flat across it (623 s / 419 s / 344 s), and `Install vcpkg dependencies` 102–109 s against 3430–4304 s.
  healthy=$(jq -nc '{workflow: "build.yml", commit: "41820344211", runId: 41820344211, jobs: [
    {name: "Build debug APK (all ABIs)", conclusion: "success",
     startedAt: "2026-11-04T09:56:00Z", completedAt: "2026-11-04T10:46:10Z", durationMs: 3010000,
     steps: [{name: "Install vcpkg dependencies", conclusion: "success",
              startedAt: "2026-11-04T10:22:55Z", completedAt: "2026-11-04T10:24:38Z", durationMs: 103000},
             {name: "Build debug APK", conclusion: "success", durationMs: 623000},
             {name: "Run unit tests", conclusion: "success", durationMs: 419000},
             {name: "Generate coverage reports", conclusion: "success", durationMs: 344000}]}]}')

  # The regressed pipeline: every Gradle step is the healthy one's, and the one step outside Gradle is an hour
  # longer. The row files, and its claim names the step that grew rather than only the job's number.
  printf '%s\n' "$(jq -c '.jobs[0].durationMs = 6540000
    | .jobs[0].steps |= map(if .name == "Install vcpkg dependencies" then .durationMs = 3430000 else . end)' \
    <<< "$healthy")" > "$record"
  issues_fixture "$dir" '[]'
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only build-duration --apply --input "$record" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_contains "$out" "verdict=violation" \
    "a job past the row's ceiling is a violation however flat its Gradle steps are: $out"
  assert_contains "$out" "measurement=6540000" "the measurement is the job's own wall time"
  assert_eq "1" "$(condition_creates "$log")" "the condition is filed"
  fp=$(fingerprint_of job "Build debug APK (all ABIs)")
  assert_contains "$(log_text "$log")" "$fp" \
    "the filed condition's identity is that job, so a later run annotates it rather than filing again"
  assert_contains "$(log_text "$log")" "Install vcpkg dependencies" \
    "the claim names the step that grew"

  # The same pipeline with that one step at its measured 103 s: the row is clear, so the verdict is a measurement
  # of the record rather than a constant — and the ceiling is the row's, read from the registry.
  log="$dir/calls-healthy.log"; : > "$log"
  printf '%s\n' "$healthy" > "$record"
  issues_fixture "$dir" '[]'
  healthy_out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only build-duration --apply --input "$record" 2>&1)
  status=$?
  assert_eq "0" "$status" "the healthy run succeeds: $healthy_out"
  assert_not_contains "$healthy_out" "verdict=violation" \
    "a job inside the ceiling is no condition, whatever the record's other fields are: $healthy_out"
  assert_eq "0" "$(condition_creates "$log")" "nothing is filed for a pipeline inside its ceiling"

  # The row declares the record as its input, so the publisher and the fetcher are paired by the registry rather
  # than by a path a reader has to know (spec `backlog-sensors`, "A row's declared input is published").
  assert_eq "build/job-timings.json" \
    "$(jq -r '.rows[] | select(.id == "build-duration") | .input' "$SENSORS_ENGINE/sensors.json")" \
    "the row declares the record the fetcher writes and the publisher lists"
}

case_hotspot_ranksBySizeTimesChanges() {
  local dir out first hits
  dir=$(scratch)
  cd "$dir" || fail "cannot enter the fixture repository"
  printf 'x%.0s' $(seq 1 1000) > big.txt
  printf 'y%.0s' $(seq 1 100) > small.txt
  git init -q -b main . >/dev/null 2>&1
  git add -A >/dev/null 2>&1
  git -c user.email=selftest@example.invalid -c user.name=selftest commit -qm one >/dev/null 2>&1
  printf 'more\n' >> big.txt
  git add -A >/dev/null 2>&1
  git -c user.email=selftest@example.invalid -c user.name=selftest commit -qm two >/dev/null 2>&1
  printf 'more\n' >> big.txt
  git add -A >/dev/null 2>&1
  git -c user.email=selftest@example.invalid -c user.name=selftest commit -qm three >/dev/null 2>&1

  out=$(SENSORS_ID=hotspot SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/hotspot-report.sh" 2>&1)
  first=$(printf '%s\n' "$out" | grep '^hotspot: ' | head -1)
  assert_contains "$first" "path=big.txt" "the larger, more often changed path ranks first"
  assert_contains "$out" "size=1010" "the size is the path's own"

  # the bound is the registry's, not the script's
  hits=$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/hotspot-report.sh" || true)
  assert_empty "$hits" "the script holds no threshold constant"
  assert_contains "$(cat "$SENSORS_ENGINE/hotspot-report.sh")" 'SENSORS_THRESHOLD' "the bound comes from the row"
}

# The churn row's bound is fitted to the tree it watches, not to the smallest file in it: a path changed once
# scores its own size, so a bound below the largest file the row watches is passed by *existing*, and one tick
# then files an item for nearly every path — 358 paths past 5 000 over the 200-commit window of this tree, one
# every 6 s in the 2026-10-26 tick (issue #665). The bound is read from the row, so a refit is an edit there and
# this case keeps asserting the property rather than the number.
case_hotspot_theBoundIsAboveOneChangedFile() {
  local dir row threshold comparison out largest i

  row=$(jq -c '.rows[] | select(.id == "hotspot")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no hotspot row"
  threshold=$(jq -r '.threshold' <<< "$row")
  comparison=$(jq -r '.comparison' <<< "$row")
  assert_eq "greater-than" "$comparison" "the row fires above its bound"

  # Two paths: one is merely present (6 000 bytes, changed once, so its score is its own size), the other is
  # churned (400 000 bytes, changed seven times, so its score is 2 800 378). The churned size is not decoration:
  # the property the second half of this case asserts is that the bound sits above the largest file the row
  # watches, so the fixture's own score has to clear that file too — at 200 000 bytes it no longer did once
  # `tools/loop/tests/loop-cases.sh` passed 1 400 378 bytes, and the two assertions became unsatisfiable
  # together (measured 2026-11-16).
  dir=$(scratch)
  cd "$dir" || fail "cannot enter the fixture repository"
  head -c 6000 /dev/zero | tr '\0' x > once.txt
  head -c 400000 /dev/zero | tr '\0' y > churned.txt
  git init -q -b main . >/dev/null 2>&1
  git add -A >/dev/null 2>&1
  git -c user.email=selftest@example.invalid -c user.name=selftest commit -qm one >/dev/null 2>&1
  for i in 1 2 3 4 5 6; do
    printf 'change %s\n' "$i" >> churned.txt
    git add -A >/dev/null 2>&1
    git -c user.email=selftest@example.invalid -c user.name=selftest commit -qm "change $i" >/dev/null 2>&1
  done

  out=$(SENSORS_ID=hotspot SENSORS_ROOT="$dir" SENSORS_THRESHOLD="$threshold" SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/hotspot-report.sh" 2>&1)
  assert_contains "$out" '"path":"churned.txt"' "a path changed seven times is past the bound"
  assert_not_contains "$out" '"path":"once.txt"' "a path changed once is not a hotspot, whatever its size"

  # The same property over the tree the row actually watches: the bound is above the largest file in that
  # tree, so no single change of a file it watches can cross it — crossing it takes a second change. That tree
  # is the tracked one minus the change tree, whose exclusion the row carries and the case below asserts;
  # measuring every tracked blob would instead assert the property about a run's evidence log, which the row
  # does not watch.
  largest=$(cd "$SENSORS_REPO_ROOT" && LC_ALL=C git ls-files -z ':(exclude)openspec/changes/' |
    LC_ALL=C xargs -0 -r wc -c 2>/dev/null |
    awk '$NF != "total" && $1 + 0 > m { m = $1 + 0 } END { print m + 0 }')
  [ "$largest" -gt 0 ] || fail "no tracked file could be measured"
  [ "$threshold" -gt "$largest" ] ||
    fail "the row's bound ($threshold) is not above the largest file it watches ($largest bytes), so one change of that file is a hotspot"
}

# The change tree is not the source tree, and the hotspot row carries the distinction the size row does:
# `openspec/changes/**` holds a change's prose and the evidence a run left — a full device log, gate logs,
# screenshots — which no build compiles and no session reads. Measured 2026-11-13: the largest blob this tree
# holds is the 4 349 247-byte device log of an archived change, so a row that watched it would have its bound
# fitted to a pile rather than to the tree, and one touch of that log would be a condition. The scope is the
# measurement's, so the filter is the measurement's line and this case is what holds it there.
case_hotspot_theChangeTreeIsNotAWatchPath() {
  local dir threshold out findings

  threshold=$(jq -r '.rows[] | select(.id == "hotspot") | .threshold' "$SENSORS_ENGINE/sensors.json")

  # Three files of the same size, each past the row's own bound by one byte: a live source file, an archived
  # change's evidence log and an open change's. Only the first is a path this row watches, and the bound is
  # read from the row so the arithmetic stays the fixture's, not a second copy of the row's number.
  dir=$(scratch)
  mkdir -p "$dir/app/src/main/java" "$dir/openspec/changes/archive/a-change/evidence" \
    "$dir/openspec/changes/an-open-change/evidence"
  head -c $((threshold + 1)) /dev/zero | tr '\0' x > "$dir/app/src/main/java/Big.kt"
  head -c $((threshold + 1)) /dev/zero | tr '\0' y \
    > "$dir/openspec/changes/archive/a-change/evidence/device-logcat-full.log"
  head -c $((threshold + 1)) /dev/zero | tr '\0' z > "$dir/openspec/changes/an-open-change/evidence/gate.log"
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$dir" one

  out=$(cd "$dir" && SENSORS_ID=hotspot SENSORS_ROOT="$dir" SENSORS_THRESHOLD="$threshold" \
    SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/hotspot-report.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"app/src/main/java/Big.kt"' \
    "a source file past the bound is still its own condition: $out"
  # …and it carries its own size, not the zero a scope that swallowed the count would leak into it.
  assert_contains "$findings" "\"measurement\":\"$((threshold + 1))\"" \
    "the source file still reports its own size: $out"
  assert_not_contains "$findings" 'device-logcat-full.log' \
    "a device log a past run left as evidence is not a watched path: $findings"
  assert_not_contains "$findings" 'gate.log' \
    "a change that is still open is not a source tree either: $findings"
  # The ranking is what a person reads, so it names the change tree no more than the findings do.
  assert_not_contains "$out" 'openspec/changes/' \
    "no path under the change tree reaches the ranking: $out"

  # A condition recorded on such a path clears on its own identity, with no score invented for a file the row
  # does not watch — the half that lets an item filed before the scope landed close.
  out=$(cd "$dir" && SENSORS_ID=hotspot SENSORS_ROOT="$dir" SENSORS_THRESHOLD="$threshold" \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"path":"openspec/changes/archive/a-change/evidence/device-logcat-full.log"}}]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/hotspot-report.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"openspec/changes/archive/a-change/evidence/device-logcat-full.log"' \
    "a recorded condition on an evidence log clears under its own path: $out"
  assert_contains "$findings" '"verdict":"clear"' "the evidence log's condition is a clear: $out"
  assert_contains "$findings" '"measurement":"outside-scope"' \
    "the clear carries no score for a path the row does not watch: $out"
}

# The size row: one condition per tracked source file, in the unit and scope the item's recorded decision
# named — lines per file, Kotlin and Java, tests included, the native sources out. The bound is the row's, so
# the case reads it from the registry and proves the script applies it rather than restating it; the unit and
# the scope are the measurement's own constants, named in its header (issue #196, design D9/D10).
case_sensors_sourceSizeRow() {
  local dir row out findings status hits

  row=$(jq -c '.rows[] | select(.id == "source-size")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no source-size row"
  assert_eq "1000" "$(jq -r '.threshold' <<< "$row")" "the row's bound is the 1000 lines the decision recorded"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "the row fires above its bound"
  assert_eq '["path"]' "$(jq -c '.fingerprint.fields' <<< "$row")" "the condition's identity is the path"
  assert_eq "improvement" "$(jq -r '.class' <<< "$row")" "the row files an improvement"

  # A fixture repository: one Kotlin file past the bound, one Java file inside it, and two files that are
  # past every bound and are not the row's business — the native sources and prose.
  dir=$(scratch)
  mkdir -p "$dir/app/src/main/java" "$dir/app/src/main/cpp" "$dir/docs"
  seq 1 1600 | sed 's/^/\/\/ line /' > "$dir/app/src/main/java/Big.kt"
  seq 1 10 | sed 's/^/\/\/ line /' > "$dir/app/src/main/java/Small.java"
  seq 1 5000 | sed 's/^/\/\/ line /' > "$dir/app/src/main/cpp/native_thing.cpp"
  seq 1 4000 | sed 's/^/a line of prose /' > "$dir/docs/NOTES.md"
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$dir" one

  out=$(cd "$dir" && SENSORS_ID=source-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1500 \
    SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/source-size.sh" 2>&1)
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"app/src/main/java/Big.kt"' "the file past the bound is its own condition"
  assert_contains "$findings" '"measurement":"1600"' "the measurement is the file's own line count"
  assert_contains "$findings" '"verdict":"violation"' "a file past the bound is a violation"
  assert_not_contains "$findings" 'Small.java' "a file inside the bound is no condition"
  assert_not_contains "$findings" 'native_thing.cpp' "a file outside the measured languages is no condition"
  assert_not_contains "$findings" 'NOTES.md' "a file that is neither Kotlin nor Java is outside the row"

  # The bound is the registry's, not the script's: retuning the check is one edit in `sensors.json`.
  hits=$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/metrics/source-size.sh" || true)
  assert_empty "$hits" "the script holds no threshold constant"
  assert_contains "$(cat "$SENSORS_ENGINE/metrics/source-size.sh")" 'SENSORS_THRESHOLD' \
    "the bound comes from the row"

  # A tree with nothing past the bound still reaches a verdict: the runner reads a row that printed no
  # finding as a failed check, so the clear has to be printed (`backlog-sensors`, three outcomes).
  git -C "$dir" rm -q app/src/main/java/Big.kt
  git_commit "$dir" two
  out=$(cd "$dir" && SENSORS_ID=source-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1500 \
    SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/source-size.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"clear"' "a tree inside the bound reports a clear: $out"
  assert_contains "$findings" '"path":"none"' "the row-level clear carries the row's own identity: $out"
  assert_not_contains "$findings" '"verdict":"violation"' "nothing is past the bound"

  # A recorded open condition whose path has dropped under the bound clears under that path: the issue that
  # carries the condition closes on the identity it holds (design D4), so the clear has to name the path and
  # measure it, rather than fall through to the row-level `none`.
  out=$(cd "$dir" && SENSORS_ID=source-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1500 \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"path":"app/src/main/java/Small.java"}}]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/source-size.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"app/src/main/java/Small.java"' \
    "a recorded condition inside the bound clears under its own path: $out"
  assert_contains "$findings" '"measurement":"10"' "the clear measures the path it names: $out"
  assert_contains "$findings" '"verdict":"clear"' "a recorded condition inside the bound is a clear: $out"
  assert_not_contains "$findings" '"path":"none"' "a cleared condition is not the row-level clear: $out"

  # A tree git cannot list is the third outcome, never a clean one: an unreadable source list would otherwise
  # reach the tracker as "no file is past the bound" ("The check itself failed").
  dir=$(scratch)
  out=$(cd "$dir" && GIT_CEILING_DIRECTORIES="$SENSORS_TMP" SENSORS_ID=source-size SENSORS_ROOT="$dir" \
    SENSORS_THRESHOLD=1500 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/source-size.sh" 2>&1)
  assert_contains "$out" '"verdict":"error"' "a tree git cannot list is a failed check, not a clear: $out"
}

# The change tree is not the source tree: a change keeps a frozen copy of a file as review evidence —
# `2026-10-25-fix-auto-map-renderer-file-size` keeps its 2 307-line head snapshot under
# `openspec/changes/archive/<change>/evidence/`, past the bound after the live file dropped under it — and no
# build reads that copy. Measured 2026-10-26 (issue #670): with the row's real fixture list the snapshot alone
# was the only condition the real tree carried, so the row refiles an item about evidence its own subject
# produced and the item can never clear. The scope is the measurement's, so the exclusion is the measurement's
# line, not the registry's.
case_sensors_sourceSizeSkipsTheChangeTree() {
  local dir out findings

  dir=$(scratch)
  mkdir -p "$dir/app/src/main/java" "$dir/openspec/changes/archive/a-change/evidence" \
    "$dir/openspec/changes/an-open-change/evidence"
  seq 1 1600 | sed 's/^/\/\/ line /' > "$dir/app/src/main/java/Big.kt"
  seq 1 1600 | sed 's/^/\/\/ line /' > "$dir/openspec/changes/archive/a-change/evidence/Head.kt"
  seq 1 1600 | sed 's/^/\/\/ line /' > "$dir/openspec/changes/an-open-change/evidence/Case.kt"
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$dir" one

  out=$(cd "$dir" && SENSORS_ID=source-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1500 \
    SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/source-size.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"app/src/main/java/Big.kt"' \
    "a live source file past the bound is still its own condition: $out"
  # …and it carries its own line count, not the zero the change tree's exclusion must not leak into it: a scope
  # that swallowed the count while keeping the path would pass the assertion above.
  assert_contains "$findings" '"measurement":"1600"' \
    "the live source file still reports its own line count: $out"
  assert_not_contains "$findings" 'Head.kt' \
    "a frozen copy a change keeps as evidence is not a source file: $findings"
  assert_not_contains "$findings" 'Case.kt' \
    "a change that is still open is not a source tree either: $findings"

  # The recorded condition over such a path clears on its own identity, with no line count invented for a file
  # the row does not measure — the half that lets the item filed against the frozen copy close.
  out=$(cd "$dir" && SENSORS_ID=source-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=1500 \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"path":"openspec/changes/archive/a-change/evidence/Head.kt"}}]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/source-size.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"openspec/changes/archive/a-change/evidence/Head.kt"' \
    "a recorded condition on a frozen copy clears under its own path: $out"
  assert_contains "$findings" '"verdict":"clear"' "the frozen copy's condition is a clear: $out"
  assert_contains "$findings" '"measurement":"outside-scope"' \
    "the clear carries no line count for a file the row does not measure: $out"
}

# The context a session must read before it works is bounded by two declared rows (issue #197): the entry
# document every session is handed, and every section the routing table names. The pair (document, section) is
# derived from the table itself — the entry document's "Documentation Map" — so a section the table stops
# routing stops being a condition without an edit here, and a document the table does not route at all is not
# part of the start cost. The unit is bytes, counted the way `wc -c` counts them, and the line count is carried
# beside it because a document is read in lines; the fixture's expectation is measured with `wc -c`, never
# restated from the script's own arithmetic.
case_sensors_routedSectionSizeRow() {
  local dir row out findings status expected current hits

  row=$(jq -c '.rows[] | select(.id == "routed-section-size")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no routed-section-size row"
  assert_eq "12000" "$(jq -r '.threshold' <<< "$row")" "the row's bound is the 12 000 bytes the decision recorded"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "the row fires above its bound"
  assert_eq '["document","section"]' "$(jq -c '.fingerprint.fields' <<< "$row")" \
    "the condition's identity is the document and the section"
  assert_eq "improvement" "$(jq -r '.class' <<< "$row")" "the row files an improvement"
  assert_eq "routed-section" "$(jq -r '.scope' <<< "$row")" "the row measures the sections the table routes"
  assert_eq "AGENTS.md" "$(jq -r '.entry' <<< "$row")" "the table the pairs are derived from is the row's"

  dir=$(scratch)
  mkdir -p "$dir/guidelines"
  {
    printf '# a fixture project\n\n## Documentation Map\n\n| what you are changing | read |\n|---|---|\n'
    printf '| the large one | `Doc.md` §1, §3 |\n'
    printf '| the small one | `Other.md` §2 |\n\n## Tech Stack\n\n- the table ends above this heading\n'
  } > "$dir/AGENTS.md"
  {
    printf '## 1. The large one\n'
    seq 1 400 | sed 's/^/a line of prose that fills the section — and carries one em dash/'
    printf '\n## 3. Inside the bound\n'
    seq 1 5 | sed 's/^/a short line/'
    printf '\n## 4. Not routed at all\n'
    seq 1 500 | sed 's/^/a line the routing table never names/'
    printf '\n'
  } > "$dir/guidelines/Doc.md"
  printf '## 2. The small one\n\none line\n' > "$dir/guidelines/Other.md"
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$dir" one

  out=$(cd "$dir" && SENSORS_ID=routed-section-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=12000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  # The section's cost as `wc -c` counts it: the fixture's lines carry an em dash, so a character count would
  # be smaller than the byte count and this assertion would fail.
  expected=$(sed -n '/^## 1\./,/^## 3\./p' "$dir/guidelines/Doc.md" | head -n -1 | wc -c | tr -d ' ')
  assert_contains "$findings" '"document":"Doc"' "a routed section past the bound is its own condition: $out"
  assert_contains "$findings" '"section":"1"' "the condition names the section the table routes: $out"
  assert_contains "$findings" '"measurement":"'"$expected"'"' \
    "the measurement is the section's own byte count ($expected), not its character count: $out"
  assert_contains "$findings" '"verdict":"violation"' "a routed section past the bound is a violation: $out"
  # …and the line count beside the byte cost, because a document's size is read in lines.
  assert_contains "$findings" 'lines' "the finding states the section's line count beside its byte cost: $out"
  assert_not_contains "$findings" '"section":"3"' "a routed section inside the bound is no condition: $findings"
  assert_not_contains "$findings" '"document":"Other"' \
    "a routed section of another document, inside the bound, is no condition: $findings"

  # The bound is the registry's, not the script's: retuning the check is one edit in `sensors.json`.
  hits=$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/metrics/doc-context.sh" || true)
  assert_empty "$hits" "the script holds no threshold constant"
  assert_contains "$(cat "$SENSORS_ENGINE/metrics/doc-context.sh")" 'SENSORS_THRESHOLD' \
    "the bound comes from the row"

  # A recorded open condition whose section has dropped inside the bound clears under that identity: the issue
  # carrying the condition closes on the identity it holds, with the number this run measured.
  {
    printf '## 1. The large one\n\ntwo lines now\n\n## 3. Inside the bound\n'
    seq 1 5 | sed 's/^/a short line/'
    printf '\n## 4. Not routed at all\n'
  } > "$dir/guidelines/Doc.md"
  current=$(sed -n '/^## 1\./,/^## 3\./p' "$dir/guidelines/Doc.md" | head -n -1 | wc -c | tr -d ' ')
  out=$(cd "$dir" && SENSORS_ID=routed-section-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=12000 \
    SENSORS_ROW="$row" \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"document":"Doc","section":"1"}}]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"section":"1"' \
    "a recorded condition inside the bound clears under its own identity: $out"
  assert_contains "$findings" '"measurement":"'"$current"'"' "the clear measures the section it names: $out"
  assert_contains "$findings" '"verdict":"clear"' "a recorded condition inside the bound is a clear: $out"
  assert_not_contains "$findings" '"document":"none"' "a cleared condition is not the row-level clear: $out"

  # A table whose every routed section is inside the bound still reaches a verdict: the runner reads a row that
  # printed no finding as a failed check, so the clear has to be printed.
  out=$(cd "$dir" && SENSORS_ID=routed-section-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=12000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"clear"' "a read inside the bound reports a clear: $out"
  assert_contains "$findings" '"document":"none"' "the row-level clear carries the row's own identity: $out"
  assert_not_contains "$findings" '"verdict":"violation"' "nothing is past the bound"

  # A table the measurement cannot find is the third outcome, never a clean tree: an unreadable routing table
  # would otherwise reach the tracker as "no routed section is past the bound".
  dir=$(scratch)
  mkdir -p "$dir/guidelines"
  printf '# a fixture project with no routing table\n' > "$dir/AGENTS.md"
  printf '## 1. The large one\n' > "$dir/guidelines/Doc.md"
  out=$(cd "$dir" && SENSORS_ID=routed-section-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=12000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  assert_contains "$out" '"verdict":"error"' "an entry document with no routing table is a failed check: $out"
}

# An unrouted section is not the start cost: the table names the sections a session is sent to, so a section it
# does not name is read only by someone already working in that area — and a document the table does not name at
# all is not read before work starts. Both are huge in the fixture, and neither is a condition; the routed
# section beside them is, so the exclusion cannot pass by the row having measured nothing.
case_sensors_routedSectionSizeSkipsUnrouted() {
  local dir row out findings

  row=$(jq -c '.rows[] | select(.id == "routed-section-size")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no routed-section-size row"

  dir=$(scratch)
  mkdir -p "$dir/guidelines"
  {
    printf '# a fixture project\n\n## Documentation Map\n\n| what you are changing | read |\n|---|---|\n'
    printf '| the routed one | `Doc.md` §1 |\n\n## Tech Stack\n'
  } > "$dir/AGENTS.md"
  {
    printf '## 1. The routed one\n'
    seq 1 400 | sed 's/^/a line of prose that fills the section/'
    printf '\n## 2. Unrouted and large\n'
    seq 1 900 | sed 's/^/a line the routing table never names/'
    printf '\n## 3. Also unrouted\n'
    seq 1 900 | sed 's/^/another line the routing table never names/'
    printf '\n'
  } > "$dir/guidelines/Doc.md"
  {
    printf '## 1. A document the table never names\n'
    seq 1 900 | sed 's/^/a line of a document nothing routes/'
    printf '\n'
  } > "$dir/guidelines/Loose.md"

  out=$(cd "$dir" && SENSORS_ID=routed-section-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=12000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"document":"Doc"' "the routed section past the bound is still a condition: $out"
  assert_contains "$findings" '"section":"1"' "that condition is the routed section: $out"
  assert_not_contains "$findings" '"section":"2"' "a section the table does not route is not a condition: $findings"
  assert_not_contains "$findings" '"section":"3"' "a second unrouted section is not a condition either: $findings"
  assert_not_contains "$findings" 'Loose' "a document no row of the table names is not a condition: $findings"
}

# The entry document is the other half: every session is handed it before it reads anything else, so its own
# size is bounded by a row of its own, with its own bound and its own identity (the path). The two rows share
# one measurement and apply the scope each declares, so a section past the section row's bound is not this
# row's condition.
case_sensors_entryDocumentSizeRow() {
  local dir row out findings expected current

  row=$(jq -c '.rows[] | select(.id == "entry-document-size")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no entry-document-size row"
  assert_eq "32000" "$(jq -r '.threshold' <<< "$row")" "the row's bound is the 32 000 bytes the decision recorded"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "the row fires above its bound"
  assert_eq '["path"]' "$(jq -c '.fingerprint.fields' <<< "$row")" "the condition's identity is the path"
  assert_eq "improvement" "$(jq -r '.class' <<< "$row")" "the row files an improvement"
  assert_eq "entry-document" "$(jq -r '.scope' <<< "$row")" "the row measures the entry document alone"

  dir=$(scratch)
  mkdir -p "$dir/guidelines"
  {
    printf '# a fixture project\n\n## Documentation Map\n\n| what you are changing | read |\n|---|---|\n'
    printf '| a routed read | `Doc.md` §1 |\n\n## Tech Stack\n'
    seq 1 500 | sed 's/^/a fact the entry document carries before anything else is read/'
  } > "$dir/AGENTS.md"
  {
    printf '## 1. Past the section row bound\n'
    seq 1 400 | sed 's/^/a line of prose that fills the section/'
    printf '\n'
  } > "$dir/guidelines/Doc.md"

  out=$(cd "$dir" && SENSORS_ID=entry-document-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=32000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  expected=$(wc -c < "$dir/AGENTS.md" | tr -d ' ')
  assert_contains "$findings" '"path":"AGENTS.md"' "the entry document past its bound is its own condition: $out"
  assert_contains "$findings" '"measurement":"'"$expected"'"' \
    "the measurement is the entry document's own byte count ($expected): $out"
  assert_contains "$findings" '"verdict":"violation"' "the entry document past its bound is a violation: $out"
  assert_not_contains "$findings" '"document"' \
    "a routed section is not a condition of the entry document's row: $findings"

  # Shrunk inside its bound with no condition recorded, the row still reaches a verdict.
  printf '# a fixture project\n\n## Documentation Map\n\n| what you are changing | read |\n|---|---|\n| a routed read | `Doc.md` §1 |\n\n## Tech Stack\n\n- one fact\n' > "$dir/AGENTS.md"
  out=$(cd "$dir" && SENSORS_ID=entry-document-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=32000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"clear"' "an entry document inside the bound reports a clear: $out"
  assert_contains "$findings" '"path":"none"' "the row-level clear carries the row's own identity: $out"
  assert_not_contains "$findings" '"verdict":"violation"' "nothing is past the bound"

  # A recorded condition on the entry document clears under its path with the number this run measured.
  current=$(wc -c < "$dir/AGENTS.md" | tr -d ' ')
  out=$(cd "$dir" && SENSORS_ID=entry-document-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=32000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"path":"AGENTS.md"}}]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"path":"AGENTS.md"' \
    "a recorded condition inside the bound clears under its own path: $out"
  assert_contains "$findings" '"measurement":"'"$current"'"' "the clear measures the document it names: $out"
  assert_contains "$findings" '"verdict":"clear"' "a recorded condition inside the bound is a clear: $out"
  assert_not_contains "$findings" '"path":"none"' "a cleared condition is not the row-level clear: $out"
}

# The document bound (design D4): a normative `guidelines/<Concern>.md` is bounded by its own row — a 166 383-byte
# file is a condition even while every section of it is under the section bound. A companion (`.why.md`,
# `.recipes.md`) is not a normative document and is measured by no such row.
case_sensors_documentSizeRow() {
  local dir row out findings status expected

  row=$(jq -c '.rows[] | select(.id == "document-size")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no document-size row"
  assert_eq "32000" "$(jq -r '.threshold' <<< "$row")" "the row's bound is the 32 000 bytes the decision recorded"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "the row fires above its bound"
  assert_eq '["document"]' "$(jq -c '.fingerprint.fields' <<< "$row")" \
    "the condition's identity is the document"
  assert_eq "improvement" "$(jq -r '.class' <<< "$row")" "the row files an improvement"
  assert_eq "normative-document" "$(jq -r '.scope' <<< "$row")" "the row measures the normative documents"

  dir=$(scratch)
  mkdir -p "$dir/guidelines"
  printf '# a fixture project\n' > "$dir/AGENTS.md"
  {
    printf '## 1. A large normative document\n'
    seq 1 1700 | sed 's/^/a line of prose that fills the document up/'
    printf '\n'
  } > "$dir/guidelines/Doc.md"
  printf '## 1. Small\n' > "$dir/guidelines/Other.md"
  {
    printf '## §1 A companion is not a document\n'
    seq 1 1700 | sed 's/^/a line of rationale for the rule above/'
    printf '\n'
  } > "$dir/guidelines/Doc.why.md"
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$dir" one

  out=$(cd "$dir" && SENSORS_ID=document-size SENSORS_ROOT="$dir" SENSORS_THRESHOLD=32000 \
    SENSORS_ROW="$row" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1)
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  expected=$(wc -c < "$dir/guidelines/Doc.md" | tr -d ' ')
  assert_contains "$findings" '"document":"Doc"' "a normative document past the bound is its own condition: $out"
  assert_contains "$findings" '"measurement":"'"$expected"'"' \
    "the measurement is the document's byte count ($expected): $out"
  assert_contains "$findings" '"verdict":"violation"' "past the bound is a violation: $out"
  assert_not_contains "$findings" '"document":"Other"' "a document inside the bound is no condition: $findings"
  assert_not_contains "$findings" 'Doc.why' "a companion is not a normative document: $findings"

  # The bound is the registry's, not the script's.
  assert_empty "$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/metrics/doc-context.sh" || true)" \
    "the script holds no threshold constant"
}

# One line, token and file of text the normative layer must not hold, one condition per (document, token).
write_purity_fixture() { # $1 dir, $2 the body appended under the rule
  mkdir -p "$1/guidelines"
  printf '# a fixture project\n' > "$1/AGENTS.md"
  {
    printf '# Doc Specification\n\n## 1. A rule\n\n- **Rule: a rule.** The refusal path.\n\n'
    printf '%s\n' "$2"
  } > "$1/guidelines/Doc.md"
  git -C "$1" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$1" one
}

purity_findings() { # $1 dir, $2 row
  ( cd "$1" && SENSORS_ID=normative-purity SENSORS_ROOT="$1" SENSORS_THRESHOLD=1 \
    SENSORS_ROW="$2" SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/doc-context.sh" 2>&1 ) | grep '^{' || true
}

case_sensors_normativePurityRow() {
  local row dir findings
  row=$(jq -c '.rows[] | select(.id == "normative-purity")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no normative-purity row"
  assert_eq '["document","token"]' "$(jq -c '.fingerprint.fields' <<< "$row")" \
    "the condition's identity is the document and the token"
  assert_eq "normative-purity" "$(jq -r '.scope' <<< "$row")" "the row measures the purity of the normative documents"
  assert_eq "improvement" "$(jq -r '.class' <<< "$row")" "the row files an improvement"

  dir=$(scratch)
  write_purity_fixture "$dir" 'Measured (measured 2026-10-31): the rule was added.'
  findings=$(purity_findings "$dir" "$row")
  assert_contains "$findings" '"document":"Doc"' "a measured figure in a normative document is a condition: $findings"
  assert_contains "$findings" '"token":"measured"' "the condition names the token: $findings"
  assert_contains "$findings" '"verdict":"violation"' "it is a violation: $findings"
}

# A `(measured YYYY-…)` figure in a normative document is a condition with the file, the line and the token.
case_layers_aFigureInANormativeDocumentIsACondition() {
  local row dir findings
  row=$(jq -c '.rows[] | select(.id == "normative-purity")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no normative-purity row"
  dir=$(scratch)
  write_purity_fixture "$dir" 'Measured (measured 2026-10-31): the rule was added.'
  findings=$(purity_findings "$dir" "$row")
  assert_contains "$findings" '"document":"Doc"' "the figure is reported with its file: $findings"
  assert_contains "$findings" '"token":"measured"' "the figure is reported with its token: $findings"
  assert_contains "$findings" '"measurement":"7"' "the figure is reported with the line that carries it: $findings"
}

# A `### Why …` heading in a normative document is a condition, so rationale cannot re-enter the layer it left.
case_layers_aWhyHeadingInANormativeDocumentIsACondition() {
  local row dir findings
  row=$(jq -c '.rows[] | select(.id == "normative-purity")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no normative-purity row"
  dir=$(scratch)
  write_purity_fixture "$dir" '### Why the rule exists

Because the measurement said so.'
  findings=$(purity_findings "$dir" "$row")
  assert_contains "$findings" '"token":"why"' "the rationale heading is a condition: $findings"
  assert_contains "$findings" '"measurement":"7"' "the heading is reported with its line: $findings"
}

# A fenced block that is just a command — the rule's own statement, with no output — is not a condition.
case_layers_aCommandThatIsTheRuleIsNotACondition() {
  local row dir findings
  row=$(jq -c '.rows[] | select(.id == "normative-purity")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no normative-purity row"
  dir=$(scratch)
  write_purity_fixture "$dir" $'```\n./gradlew :app:assembleDebug\n```'
  findings=$(purity_findings "$dir" "$row")
  assert_not_contains "$findings" '"verdict":"violation"' \
    "a fenced block holding only a command is not a condition: $findings"
  assert_contains "$findings" '"verdict":"clear"' "the row still reaches a verdict: $findings"
}

# The priority invariant as a scheduled check (issue #292): an item whose band label and the marker the pass
# wrote disagree was reported only when a person ran `check-metadata.sh --live` by hand, so drift from any
# writer — a hand edit on the tracker included — stayed invisible and every check stayed green. The row
# measures through that same command rather than through a second copy of the rule, and files one condition per
# item and disagreement, so an item closes when that pair agrees again.
case_sensors_metadataDriftRow() {
  local row dir out findings status hits settled
  row=$(jq -c '.rows[] | select(.id == "metadata-invariant")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no metadata-invariant row"
  assert_eq '["issue","code"]' "$(jq -c '.fingerprint.fields' <<< "$row")" \
    "a drift's identity is the item and the disagreement it carries"
  assert_eq "bug" "$(jq -r '.class' <<< "$row")" "a drifted pair is filed as a bug"
  assert_eq "file+close" "$(jq -r '.lifecycle' <<< "$row")" "the row owns its conditions' closure"
  # A row the pipeline does not select never runs, whatever the registry says: the two `--rows` lists in the
  # pipeline are the registry's whole execution plan (`workflow#aRedRecordRunsNoRecordRow`). This row reads the
  # tracker and not the build, so it belongs to the step that runs for a red record too.
  hits=$(awk '/^ +if: / { gate = $0 }
             /run: bash tools\/sensors\/run\.sh --due .*--rows / { printf "%s\t%s\n", gate, $0 }' \
    "$SENSORS_REPO_ROOT/.github/workflows/sensors.yml" | grep -- 'metadata-invariant' || true)
  assert_eq "1" "$(printf '%s\n' "$hits" | grep -c .)" "one row step selects the check"
  assert_not_contains "$hits" "conclusion == 'success'" \
    "the row runs for a red record too, because it reads the tracker rather than the build"

  # The measurement is the command that owns the invariant, not a second copy of it: the row and a person's
  # hand run cannot disagree about what a drift is.
  assert_contains "$(cat "$SENSORS_ENGINE/metrics/metadata-invariant.sh")" 'check-metadata.sh' \
    "the measurement runs the command that owns the rule"
  hits=$(grep -n 'band=\|score=\|prio:' "$SENSORS_ENGINE/metrics/metadata-invariant.sh" || true)
  assert_empty "$hits" "the measurement restates no part of the marker grammar"

  # A tracker whose two halves agree on one item and disagree on two: a band label with no marker line, and a
  # marker line with no band label — the two shapes a hand edit on the web UI produces.
  settled='<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=deadbeef at=2026-10-24 -->'
  dir=$(scratch)
  issues_fixture "$dir" "$(jq -nc --arg settled "$settled" '[
    {number: 278, title: "a band label and no marker", state: "OPEN", stateReason: "",
     body: "an item the pass wrote, then a hand edit removed the marker line",
     labels: [{name: "class/bug"}, {name: "prio/p3"}]},
    {number: 279, title: "a marker and no band label", state: "OPEN", stateReason: "",
     body: ("an item the pass wrote, then a hand edit removed the band label\n\n" + $settled),
     labels: [{name: "class/bug"}]},
    {number: 280, title: "a pair that agrees", state: "OPEN", stateReason: "",
     body: ("the pass wrote both halves\n\n" + $settled),
     labels: [{name: "class/bug"}, {name: "prio/p3"}]}
  ]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=metadata-invariant \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/metadata-invariant.sh" 2>&1)
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"issue":"278"' "the item whose marker a hand edit removed is a condition: $out"
  assert_contains "$findings" '"code":"label-without-marker"' "the condition names the invariant broken: $out"
  assert_contains "$findings" '"issue":"279"' "the item whose label a hand edit removed is a condition: $out"
  assert_contains "$findings" '"code":"marker-without-label"' "the second shape is its own condition: $out"
  assert_not_contains "$findings" '"issue":"280"' "an item whose two halves agree is no condition"
  assert_eq "2" "$(printf '%s\n' "$findings" | grep -c '"verdict":"violation"')" \
    "one condition per drifted item, and none for the agreeing one: $out"

  # A tracker with nothing drifting still reaches a verdict: the runner reads a row that printed no finding as
  # a failed check, so the clear has to be printed (`backlog-sensors`, three outcomes).
  dir=$(scratch)
  issues_fixture "$dir" "$(jq -nc --arg settled "$settled" '[
    {number: 280, title: "a pair that agrees", state: "OPEN", stateReason: "",
     body: ("the pass wrote both halves\n\n" + $settled),
     labels: [{name: "class/bug"}, {name: "prio/p3"}]}
  ]')"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=metadata-invariant \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/metadata-invariant.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"clear"' "a tracker with no drift reports a clear: $out"
  assert_contains "$findings" '"issue":"none"' "the row-level clear carries the row's own identity: $out"
  assert_not_contains "$findings" '"verdict":"violation"' "nothing is drifting"

  # A tracker read that answers nothing is the third outcome, never a clean tracker: an unreadable answer would
  # otherwise reach the tracker as "no item drifts" (`backlog-sensors`, the check itself failed).
  dir=$(scratch)
  printf 'not the tracker\n' > "$dir/issues.json"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=metadata-invariant \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/metadata-invariant.sh" 2>&1)
  assert_contains "$out" '"verdict":"error"' "an unreadable tracker read is a failed check, not a clear: $out"
}

# A drift that is repaired clears under the identity the issue holds, so the issue closes on its own record and
# a still-drifted pair is never reported as cleared (design D4; `backlog-sensors`, "The condition has cleared").
case_sensors_metadataDriftClearsUnderItsOwnIdentity() {
  local dir out findings fp settled
  settled='<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=deadbeef at=2026-10-24 -->'
  fp=$(fingerprint_of issue 278 code label-without-marker)
  local conditions
  conditions=$(jq -nc '{state: "OPEN", condition: {issue: "278", code: "label-without-marker"}}')

  # Still drifting: the recorded condition stays a violation under its own fingerprint and prints no clear.
  dir=$(scratch)
  issues_fixture "$dir" "$(jq -nc '[
    {number: 278, title: "a band label and no marker", state: "OPEN", stateReason: "",
     body: "an item the pass wrote, then a hand edit removed the marker line",
     labels: [{name: "class/bug"}, {name: "prio/p3"}]}
  ]')"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=metadata-invariant \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS="[$conditions]" \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/metadata-invariant.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" "\"fingerprint\":\"$fp\"" "the drift keeps the identity the issue holds: $out"
  assert_contains "$findings" '"verdict":"violation"' "a still-drifted pair is no clear: $out"
  assert_not_contains "$findings" '"verdict":"clear"' "nothing cleared while the pair still disagrees: $out"

  # Repaired: the same recorded condition clears under that identity, naming the item and the invariant.
  dir=$(scratch)
  issues_fixture "$dir" "$(jq -nc --arg settled "$settled" '[
    {number: 278, title: "a pair that agrees", state: "OPEN", stateReason: "",
     body: ("the pass wrote both halves\n\n" + $settled),
     labels: [{name: "class/bug"}, {name: "prio/p3"}]}
  ]')"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=metadata-invariant \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS="[$conditions]" \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/metadata-invariant.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" "\"fingerprint\":\"$fp\"" "the clear names the identity the issue carries: $out"
  assert_contains "$findings" '"verdict":"clear"' "a repaired pair is a clear: $out"
  assert_contains "$findings" '"issue":"278"' "the clear names the item that was repaired: $out"
  assert_not_contains "$findings" '"issue":"none"' "a cleared condition is not the row-level clear: $out"
}

case_sensors_packageSizeConsumesAnArtifact() {
  local dir artifact out hits
  dir=$(scratch)
  artifact="$dir/package.bin"
  printf 'x%.0s' $(seq 1 2048) > "$artifact"

  out=$(SENSORS_ID=package-size SENSORS_ROOT="$dir" SENSORS_INPUT="$artifact" \
    SENSORS_THRESHOLD=1.1 SENSORS_BASELINE=1000 SENSORS_COMPARISON=baseline-multiple \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-size.sh" 2>&1)
  assert_contains "$out" '"verdict":"violation"' "a package past its baseline bound is a violation"
  assert_contains "$out" '"measurement":"2048"' "the size is the measurement"

  hits=$(grep -n 'gradlew\|assemble' "$SENSORS_ENGINE"/*.sh 2>/dev/null || true)
  assert_empty "$hits" "no sensor builds anything of its own"
}

case_sensors_coverageRow() {
  local dir log out report status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  report="$dir/coverage.json"
  jq -n '{modules: {"app": 61.5, "core": 88.0}}' > "$report"
  issues_fixture "$dir" '[]'

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only coverage --apply --input "$report" 2>&1)
  status=$?
  assert_eq "0" "$status" "the coverage run succeeds: $out"
  # The module under its floor is a condition issue; the module above it is a clear, which files the row's
  # record instead.
  assert_eq "1" "$(condition_creates "$log")" "the module under its floor is its own condition"
  assert_eq "1" "$(record_creates "$log")" "the module inside its floor reaches the row's record"
  assert_contains "$out" "measurement=61.5" "the violating module's number is the measurement"

  # the same number again: the second run annotates the issue it already has
  log="$dir/calls2.log"; : > "$log"
  local fp
  fp=$(fingerprint_of module app)
  issues_fixture "$dir" "[$(issue_record 111 OPEN "" coverage \
    "$(printf 'body\n<!-- fingerprint: %s -->' "$fp")")]"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only coverage --apply --input "$report" 2>&1)
  assert_eq "0" "$(condition_creates "$log")" "the same module is not filed a second condition"
  assert_contains "$(cat "$log")" "issue comment 111" "the measurement is recorded on the existing issue"
}

# Two conditions of one row, filed by one run, are two titles a reader can tell apart — the item and the
# disagreement it carries — while each keeps the identity it already had (issue #1034; `backlog-sensors`,
# "A filing's title names the drift it reports"). A constant title makes a reader open both items to learn
# they are two repairs, and makes the queue count two where a person counts a finding per title.
case_sensors_twoDriftedItemsFileUnderTwoTitles() {
  local dir log out settled fp278 fp279
  settled='<!-- prio: band=p3 score=5 sev=3 reach=1 conf=2 occ=1 basis=deadbeef at=2026-10-24 -->'
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" "$(jq -nc --arg settled "$settled" '[
    {number: 278, title: "a band label and no marker", state: "OPEN", stateReason: "",
     body: "an item the pass wrote, then a hand edit removed the marker line",
     labels: [{name: "class/bug"}, {name: "prio/p3"}]},
    {number: 279, title: "a marker and no band label", state: "OPEN", stateReason: "",
     body: ("an item the pass wrote, then a hand edit removed the band label\n\n" + $settled),
     labels: [{name: "class/bug"}]}
  ]')"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only metadata-invariant --apply 2>&1)

  assert_eq "2" "$(condition_creates "$log")" "the two drifted items are two conditions: $out"
  assert_contains "$(create_titles "$log")" "#278: label-without-marker" \
    "the first drift's title names the item and the disagreement it carries: $(create_titles "$log")"
  assert_contains "$(create_titles "$log")" "#279: marker-without-label" \
    "the second drift's title names its own item and disagreement"

  # Two titles, and still two identities: the item and the disagreement each filing carries is its own, which
  # is why the second was filed at all rather than refused as the first one's duplicate.
  fp278=$(fingerprint_of issue 278 code label-without-marker)
  fp279=$(fingerprint_of issue 279 code marker-without-label)
  assert_contains "$(log_text "$log")" "<!-- fingerprint: $fp278 -->" \
    "the first drift keeps the identity of its own item and disagreement"
  assert_contains "$(log_text "$log")" "<!-- fingerprint: $fp279 -->" \
    "the second drift keeps its own identity, so two filings are two conditions"
}

# The same rule over the row that files by path: two files past the bound are two titles, and the title is
# the file and its line count rather than one constant sentence per row (issue #1034).
case_sensors_twoOversizedFilesFileUnderTwoTitles() {
  local dir log out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  mkdir -p "$dir/repo/app/src/main/java"
  seq 1 1600 | sed 's/^/\/\/ line /' > "$dir/repo/app/src/main/java/Big.kt"
  seq 1 1700 | sed 's/^/\/\/ line /' > "$dir/repo/app/src/main/java/Huge.java"
  git -C "$dir/repo" init -q -b main >/dev/null 2>&1 || fail "could not create the fixture repository"
  git_commit "$dir/repo" one
  # The engine is the real one, linked into the fixture tree: the run resolves its own row's command, its
  # registry and its profile against the root it was started in, and that root has to be the tree the row
  # measures. The link is not committed, so the row never counts it.
  ln -s "$SENSORS_REPO_ROOT/tools" "$dir/repo/tools"
  issues_fixture "$dir" '[]'

  out=$(cd "$dir/repo" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only source-size --apply 2>&1)

  assert_eq "2" "$(condition_creates "$log")" "the two files past the bound are two conditions: $out"
  assert_contains "$(create_titles "$log")" "app/src/main/java/Big.kt: 1600 lines" \
    "the first file's title names the path and its line count: $(create_titles "$log")"
  assert_contains "$(create_titles "$log")" "app/src/main/java/Huge.java: 1700 lines" \
    "the second file's title names its own path and line count"
}

# …and over the row that files by failing job and case: two causes of a red main are two titles, because the
# two items are two repairs even while the sentence "the main build is red" is the same for both (#1034).
case_sensors_twoFailingCasesFileUnderTwoTitles() {
  local dir log artifact out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  artifact="$dir/gate-result.json"

  jq -n '{result: "FAILURE", job: "app:testMobileDebugUnitTest", case: "com.naviveylin.FooTest.bar"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-main --apply --input "$artifact" 2>&1)
  jq -n '{result: "FAILURE", job: "app:testMobileDebugUnitTest", case: "com.naviveylin.FooTest.baz"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-main --apply --input "$artifact" 2>&1)

  assert_eq "2" "$(condition_creates "$log")" "two failing cases are two conditions: $out"
  assert_contains "$(create_titles "$log")" "the build is red: app:testMobileDebugUnitTest/com.naviveylin.FooTest.bar" \
    "the first cause's title names the job and the case: $(create_titles "$log")"
  assert_contains "$(create_titles "$log")" "the build is red: app:testMobileDebugUnitTest/com.naviveylin.FooTest.baz" \
    "the second cause's title names its own job and case"
}

case_sensors_brokenMainGreenReportsClear() {
  # A green build with no condition recorded is a verdict, not silence: the runner reads a row that printed
  # nothing as a failed check, so the row has to say which of the three outcomes it reached.
  local dir log artifact out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  artifact="$dir/gate-result.json"
  jq -n '{result: "success", job: "gate", case: "the-build"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-main --apply --input "$artifact" --json 2>&1)
  assert_contains "$out" '"verdict":"clear"' "a green build reports a clear"
  assert_contains "$out" '"row":"broken-main"' "the finding is the row's own"
  assert_eq "0" "$(condition_creates "$log")" "a green build files no condition issue"
  assert_eq "1" "$(record_creates "$log")" "a green build still reaches the tracker, on the row's record"
  assert_eq "0" "$(recorded "$log" 'issue close')" "and closes nothing, because no condition is recorded"
}

case_sensors_aRecordedConditionParsesToItsObject() {
  # The body record the engine writes ends with the marker's own `-->` tail, so the parser must take the object
  # between the braces and not everything up to the next `>`: the tail-tolerant pattern swallows ` --`, every
  # condition then parses to `{}`, and a green build's clear lands on a finding that owns no issue (#230).
  local dir log artifact body fp out parsed
  dir=$(scratch); log="$dir/calls.log"; : > "$log"

  # 1. The parse itself: the marker's object, and no condition at all for a body that carries no marker.
  parsed=$(
    # shellcheck source=tools/sensors/lib.sh
    source "$SENSORS_ENGINE/lib.sh"
    sensors_conditions_json '[{"number":198,"state":"OPEN","body":"red\n\n<!-- condition: {\"job\":\"build\",\"case\":\"apk\"} -->"}]' |
      jq -c '.[0].condition'
  )
  assert_eq '{"job":"build","case":"apk"}' "$parsed" "a marker with its --> tail parses to its object"
  parsed=$(
    # shellcheck source=tools/sensors/lib.sh
    source "$SENSORS_ENGINE/lib.sh"
    sensors_conditions_json '[{"number":1,"state":"OPEN","body":"no marker in this body"}]' |
      jq -c '.[0].condition'
  )
  assert_eq '{}' "$parsed" "a body with no marker carries no condition"

  # 2. The consequence: the green run closes the issue the *recorded* condition belongs to, rather than
  # reporting a clear that names the green record's own identity and so owns nothing.
  fp=$(fingerprint_of job build case apk)
  body=$(printf 'the main build is red\n\n<!-- fingerprint: %s -->\n<!-- condition: {"job":"build","case":"apk"} -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 198 OPEN null broken-main "$body")]"
  artifact="$dir/gate-result.json"
  jq -n '{result: "success", job: "gate", case: "the-build"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-main --apply --input "$artifact" --json 2>&1)
  assert_contains "$out" "\"verdict\":\"clear\"" "a green build reports a clear"
  assert_contains "$out" "\"fingerprint\":\"$fp\"" "the clear names the recorded condition's identity"
  assert_eq "1" "$(recorded "$log" 'issue close')" \
    "the issue the recorded condition identifies is the one a green build closes"
}

case_sensors_prConflictsNothingReportsClear() {
  # The same duty on the other condition row: no conflict of the owner's is a clear, and an empty report is
  # not.
  local dir log out
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  jq -n '[{number: 301, mergeable: "MERGEABLE", author: {login: "Framstag"}}]' > "$dir/prs.json"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only pr-conflicts --apply --json 2>&1)
  assert_contains "$out" '"verdict":"clear"' "no conflicting change reports a clear"
  assert_eq "0" "$(condition_creates "$log")" "a project with no conflict files no condition issue"
  assert_eq "1" "$(record_creates "$log")" "the clear still reaches the tracker, on the row's record"
}

case_sensors_brokenMainFingerprintDistinguishesCauses() {
  local dir log out status first second
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  local artifact
  artifact="$dir/gate-result.json"
  jq -n '{result: "FAILURE", job: "app:testMobileDebugUnitTest", case: "com.naviveylin.FooTest.bar"}' > "$artifact"
  first=$(SENSORS_ID=broken-main SENSORS_ROOT="$dir" SENSORS_INPUT="$artifact" \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/conditions/broken-main.sh" 2>/dev/null)
  jq -n '{result: "FAILURE", job: "app:testMobileDebugUnitTest", case: "com.naviveylin.FooTest.baz"}' > "$artifact"
  second=$(SENSORS_ID=broken-main SENSORS_ROOT="$dir" SENSORS_INPUT="$artifact" \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/conditions/broken-main.sh" 2>/dev/null)
  assert_not_contains "$first" "$(jq -r '.fingerprint' <<< "$second")" "two failing cases are two identities"

  # …and each becomes its own issue, while the same cause twice is one issue. The anchor the record
  # carries is the *condition's* fingerprint, not the check that reported it (design D4).
  local expected_bar expected_baz
  expected_bar=$(fingerprint_of job app:testMobileDebugUnitTest case com.naviveylin.FooTest.bar)
  expected_baz=$(fingerprint_of job app:testMobileDebugUnitTest case com.naviveylin.FooTest.baz)
  jq -n '{result: "FAILURE", job: "app:testMobileDebugUnitTest", case: "com.naviveylin.FooTest.bar"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-main --apply --input "$artifact" 2>&1)
  assert_contains "$(log_text "$log")" "<!-- fingerprint: $expected_bar -->" \
    "the first cause is filed under its own fingerprint"
  jq -n '{result: "FAILURE", job: "app:testMobileDebugUnitTest", case: "com.naviveylin.FooTest.baz"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-main --apply --input "$artifact" 2>&1)
  assert_eq "2" "$(recorded "$log" 'issue create')" "two causes, two issues"
  assert_contains "$(log_text "$log")" "<!-- fingerprint: $expected_baz -->" \
    "the second cause is filed under its own fingerprint"
}

case_sensors_prConflictsOnlyOwnPRs() {
  local dir log out status
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  jq -n '[{number: 201, mergeable: "CONFLICTING", author: {login: "Framstag"}},
          {number: 202, mergeable: "CONFLICTING", author: {login: "someone-else"}},
          {number: 203, mergeable: "MERGEABLE", author: {login: "Framstag"}}]' > "$dir/prs.json"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=pr-conflicts \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    SENSORS_CONDITIONS='[]' bash "$SENSORS_ENGINE/conditions/pr-conflicts.sh" 2>&1)
  assert_contains "$out" '"pr":"201"' "the owner's conflicting change is a condition"
  assert_not_contains "$out" '"pr":"202"' "a contributor's conflict is not a condition"
  assert_contains "$out" "reported, not filed — pull request #202" "…and it is reported"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only pr-conflicts --apply 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "1" "$(recorded "$log" 'issue create')" "only the owner's change is filed"
}

# ----------------------------------------------------------------------------- 6. the pipeline

case_sensors_thePipelineConditionsReadTheForge() {
  # The three states the change pipeline creates (issue #1179): how many requests stand open, how long one has
  # waited, and how often the checks come back red. They are rows of the registry and not loop cases, because a
  # condition that fires on a live tracker is not a case — and the registry files one item per condition with a
  # fingerprint whose identity is the condition, not the check that reported it.
  local dir out r id field row now recent stale
  for r in pr-open-count:scope pr-age:pr ci-red-rate:scope; do
    id=${r%%:*}; field=${r##*:}
    row=$(jq -c --arg id "$id" '.rows[] | select(.id == $id)' "$SENSORS_ENGINE/sensors.json")
    [ -n "$row" ] || fail "the registry declares no $id row"
    assert_eq "tools/sensors/conditions/pipeline.sh" "$(jq -r '.cmd' <<< "$row")" "$id reads the forge through one script"
    assert_eq "$field" "$(jq -r '.fingerprint.fields[0]' <<< "$row")" "$id's identity is its own condition"
    jq -e '.threshold != null' <<< "$row" >/dev/null || fail "$id carries no threshold"
    [ "$(jq -r '.consecutive | tonumber' <<< "$row")" -ge 1 ] || fail "$id carries no consecutive count"
  done
  [ -f "$SENSORS_ENGINE/conditions/pipeline.sh" ] || fail "no script beside the rows that name it"

  dir=$(scratch)
  issues_fixture "$dir" '[]'
  # Three requests stand, one of them older than the age bound: both readings come from the same list, and each
  # answers with its own identity so the two conditions do not collide on one fingerprint.
  now=$(date +%s); recent=$(date -u -d @$((now - 600)) +%Y-%m-%dT%H:%M:%SZ)
  stale=$(date -u -d @$((now - 432000)) +%Y-%m-%dT%H:%M:%SZ)
  jq -n --arg recent "$recent" --arg stale "$stale" \
    '[{number: 301, createdAt: $recent}, {number: 302, createdAt: $stale},
      {number: 303, createdAt: $recent}]' > "$dir/prs.json"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=pr-open-count \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=2 SENSORS_NOW="$now" \
    SENSORS_CONDITIONS='[]' bash "$SENSORS_ENGINE/conditions/pipeline.sh" 2>&1)
  assert_contains "$out" '"measurement":"3"' "the row measures how many requests stand open"
  assert_contains "$out" '"verdict":"violation"' "three against a bound of two is a condition"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=pr-age \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=72 SENSORS_NOW="$now" \
    SENSORS_CONDITIONS='[]' bash "$SENSORS_ENGINE/conditions/pipeline.sh" 2>&1)
  assert_contains "$out" '"pr":"302"' "the request older than its bound is the condition"
  assert_contains "$out" '"measurement":"120.0"' "and the age is measured in hours against the runner's clock"
  # A request inside its bound still answers, and answers clear: a reading that stopped being a violation is what
  # closes the item the earlier reading filed, so silence would leave a condition standing that no longer holds.
  assert_contains "$out" '"pr":"301"' "a request inside its bound is still read"
  printf '%s\n' "$out" | grep -q '"pr":"301","fingerprint":"[^"]*","measurement":"[^"]*","verdict":"clear"' \
    || fail "a request inside its bound does not read clear: $out"

  # Ten finished runs, five of them red: a 50 % rate against a 40 % bound is a condition, and the identity is the
  # row's own — a rate is a property of the pipeline and not of one run.
  jq -n '[range(10) | {conclusion: (if . < 5 then "failure" else "success" end)}]' > "$dir/runs.json"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=ci-red-rate \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=40 SENSORS_NOW="$now" \
    SENSORS_CONDITIONS='[]' bash "$SENSORS_ENGINE/conditions/pipeline.sh" 2>&1)
  assert_contains "$out" '"measurement":"50.0"' "the red rate is the share of finished runs that failed"
  assert_contains "$out" '"scope":"pipeline"' "and its identity is the row's own"

  # A forge that cannot be read is a record line and not a silent pass: the runner reads a row that printed nothing
  # as a failed check, and the three outcomes are what the contract has.
  rm -f "$dir/prs.json"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" SENSORS_ID=pr-open-count \
    SENSORS_ROOT="$SENSORS_REPO_ROOT" SENSORS_THRESHOLD=2 SENSORS_NOW="$now" \
    SENSORS_CONDITIONS='[]' bash "$SENSORS_ENGINE/conditions/pipeline.sh" 2>&1)
  assert_contains "$out" 'no-pull-request-list' "a forge that cannot be read is named rather than assumed clear"
}

case_sensors_aFailedScanIsItsOwnCondition() {
  # The scan pipeline sat outside every row: `sonar.yml` published no record, no row named it, and a workflow
  # that had never once succeeded read as healthy (issue #751). The condition is a *state* of the scan, and its
  # identity is the failing step, so a second, unrelated failing step is a second issue rather than a
  # reopening of the first one's record.
  local dir log artifact out row fp
  row=$(jq -c '.rows[] | select(.id == "broken-scan")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no broken-scan row"
  assert_eq "boolean" "$(jq -r '.comparison' <<< "$row")" "the scan's row fires on a state, not a number"
  assert_eq "1" "$(jq -r '.threshold' <<< "$row")" "the state is red or green"
  assert_eq "bug" "$(jq -r '.class' <<< "$row")" "a red scan files a bug"
  assert_eq '["job","step"]' "$(jq -c '.fingerprint.fields' <<< "$row")" "the identity is the failing step"
  assert_eq "scan-result.json" "$(jq -r '.input' <<< "$row")" "the record the scan publishes is the row's input"
  [ -f "$SENSORS_ENGINE/conditions/broken-scan.sh" ] || fail "no condition script beside broken-main.sh"

  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  artifact="$dir/scan-result.json"
  jq -n '{job: "sonar", step: "Scan", command: "SonarSource/sonarqube-scan-action@v7", result: "failure"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-scan --apply --input "$artifact" --json 2>&1)
  fp=$(fingerprint_of job sonar step Scan)
  assert_contains "$out" '"verdict":"violation"' "a red scan is a violation: $out"
  assert_contains "$out" '"row":"broken-scan"' "the finding is the row's own"
  assert_contains "$out" "\"fingerprint\":\"$fp\"" "the identity is the failing job and step"
  assert_eq "1" "$(condition_creates "$log")" "a red scan files one condition"

  # …and the item says what broke, not only that something did: the record carries the failing step's command
  # and the item carries it into the tracker (spec `backlog-sensors`, "A red scan is one condition, and its
  # identity is the step that broke"). The filing's body travels on the write log, so the log is where the
  # item's own text is read.
  assert_contains "$(log_text "$log")" "the scan failed at Scan" "the item names the step that broke"
  assert_contains "$(log_text "$log")" "SonarSource/sonarqube-scan-action@v7" "the item names the command that failed"

  # A second, unrelated failing step is a second item rather than a reopening of the first one's: the identity
  # is the step, so a different step is a different condition (design D4).
  jq -n '{job: "sonar", step: "Run unit tests", command: "./gradlew test", result: "failure"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-scan --apply --input "$artifact" --json 2>&1)
  fp=$(fingerprint_of job sonar step "Run unit tests")
  assert_contains "$out" "\"fingerprint\":\"$fp\"" "a second failing step carries its own identity"
  assert_eq "2" "$(condition_creates "$log")" "a second failing step files a second item"
}

case_sensors_aGreenScanClearsItsCondition() {
  # The other half of the same duty, and the reason the record carries the run's result rather than only a
  # failure: a scan that is green again clears the item its own condition opened.
  local dir log artifact out fp body
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  fp=$(fingerprint_of job sonar step Scan)
  body=$(printf 'the scan of main is red\n\n<!-- fingerprint: %s -->\n<!-- condition: {"job":"sonar","step":"Scan"} -->' "$fp")
  issues_fixture "$dir" "[$(issue_record 751 OPEN null broken-scan "$body")]"
  artifact="$dir/scan-result.json"
  jq -n '{job: "sonar", step: "", command: "", result: "success"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-scan --apply --input "$artifact" --json 2>&1)
  assert_contains "$out" '"verdict":"clear"' "a green scan reports a clear: $out"
  assert_contains "$out" "\"fingerprint\":\"$fp\"" "the clear names the recorded condition's identity"
  assert_eq "1" "$(recorded "$log" 'issue close')" \
    "the issue the recorded condition identifies is the one a green scan closes"
  assert_eq "0" "$(condition_creates "$log")" "a green scan files no condition"

  # The other half: a green record with *nothing* recorded must still report. The runner reads a row that
  # printed nothing as a failed check, so "the condition is absent" is a verdict the row has to print, on its
  # own identity — it owns no issue, so it closes nothing (spec `backlog-sensors`, "A green scan clears its
  # condition"; the counterpart is `sensors#brokenMainGreenReportsClear`).
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  artifact="$dir/scan-result.json"
  jq -n '{job: "sonar", step: "", command: "", result: "success"}' > "$artifact"
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only broken-scan --apply --input "$artifact" --json 2>&1)
  assert_contains "$out" '"verdict":"clear"' "a green scan with nothing recorded still reports a clear: $out"
  assert_contains "$out" '"row":"broken-scan"' "the clear is the row's own"
  assert_eq "0" "$(recorded "$log" 'issue close')" "a clear that owns no issue closes nothing"
  assert_eq "0" "$(condition_creates "$log")" "and files no condition"
  assert_eq "1" "$(record_creates "$log")" "a green scan still reaches the tracker, on the row's record"
}

case_workflow_onlyTwoTriggers() {
  local file out
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"

  out=$(grep -n 'pull_request\|workflow_run' "$file" || true)
  assert_empty "$out" "neither trigger is named anywhere in the file"

  # the trigger block's own keys: only the two the design permits, and a dispatch among them so the pipeline
  # can be run at all. The cap is the invariant — never a trigger that runs near a change under review. The
  # schedule is what makes a declared cadence run without a person; that its minutes cover the rows' own
  # crons is `workflow#tickMinutesCoverTheRegistryCrons` in the build inputs' cases.
  out=$(awk '/^on:/ { inside = 1; next } /^[^[:space:]]/ { inside = 0 } inside && /^[[:space:]][[:space:]]?[a-z_]+:/ { print $1 }' "$file" | sort -u | tr '\n' ' ')
  case "$out" in
    'schedule: '|'workflow_dispatch: '|'schedule: workflow_dispatch: ') ;;
    *) fail "the pipeline's triggers are outside {schedule, workflow_dispatch}: $out" ;;
  esac
  assert_contains "$out" "workflow_dispatch:" "the pipeline can be dispatched"

  out=$(grep -n "github.ref == 'refs/heads/main'" "$file" || true)
  [ -n "$out" ] || fail "the job is not pinned to the main branch"
  out=$(grep -n 'concurrency:' "$file" || true)
  [ -n "$out" ] || fail "two runs could race: no concurrency group"
  out=$(grep -n 'contents: read' "$file" || true)
  [ -n "$out" ] || fail "the workflow does not default to read-only contents"
  out=$(grep -n 'issues: write' "$file" || true)
  [ -n "$out" ] || fail "the job does not raise issues: write for itself"

  # The workflow's own token is read-only and used for exactly one thing: fetching the build pipeline's
  # record of this commit (`actions: read`). Every tracker write is still the repository-scoped
  # `SENSORS_TOKEN`, so the identity that files, comments and closes is never the ephemeral one — the rule
  # the case has always asserted, now narrowed to what the token is used *for*.
  assert_eq "1" "$(grep -c 'github.token' "$file" || true)" "the workflow's own token is used exactly once"
  out=$(grep -n 'actions: read' "$file" || true)
  [ -n "$out" ] || fail "the record fetch has no actions: read"
  fetch_line=$(grep -n "name: Fetch this commit's build record" "$file" | cut -d: -f1)
  token_line=$(grep -n 'github.token' "$file" | cut -d: -f1)
  tracker_line=$(grep -n 'name: Create the declared labels' "$file" | cut -d: -f1)
  [ -n "$fetch_line" ] && [ -n "$token_line" ] && [ -n "$tracker_line" ] ||
    fail "the record fetch step, the tracker's first step and the token are not all present"
  { [ "$fetch_line" -lt "$token_line" ] && [ "$token_line" -lt "$tracker_line" ]; } ||
    fail "the workflow's own token is used outside the record fetch"

  # Everything that writes to the tracker waits for the record, so a scheduled run whose build has not
  # finished writes nothing at all rather than creating labels, repairing a citation or closing a duplicate
  # for a measurement it cannot make (spec `backlog-sensors`). Which rows each step then runs is that step's
  # own gate: `workflow#aRedRecordRunsNoRecordRow` holds the red build's half.
  #
  # The rule is stated over the steps that write, not over how many gates the file carries: the count was
  # pinned at four and the scheduled hygiene step (#198) made it five, so the case failed for a step that did
  # carry its gate — and a count is blind in the direction this invariant cares about anyway, because a step
  # added *without* a gate leaves it unchanged.
  out=$(awk '
    function flush() {
      if (name != "" && writes) printf "%s|%s\n", (gated ? "gated" : "ungated"), name
      name = ""; gated = 0; writes = 0; running = 0; body = ""
    }
    /^[[:space:]]*- name:/ { flush(); name = $0; sub(/^[[:space:]]*- name:[[:space:]]*/, "", name); next }
    name != "" {
      if ($0 ~ /steps\.record\.outputs\.ready == .true./) gated = 1
      if ($0 ~ /^[[:space:]]+run:/) running = 1
      if (running) body = body " " $0
      if (body ~ /tools\/(issues\/(labels|resolve-stale|duplicates|create|update|close)\.sh|sensors\/run\.sh)/) writes = 1
    }
    END { flush() }
  ' "$file")
  assert_empty "$(printf '%s\n' "$out" | grep '^ungated' || true)" \
    "no step writes to the tracker before the record is ready"
  # …and the parse may not pass vacuously: the writers the workflow has are named, so a step that stops being
  # recognised as one fails here instead of silently narrowing the rule.
  for step in 'Create the declared labels' 'Repair the stale citations' \
              'Close what the tracker says about itself' 'Run the rows that measure the build' \
              'Run the condition rows and the repository rows'; do
    assert_contains "$out" "gated|$step" "the step '$step' writes to the tracker and is gated"
  done

  # The dispatch's `apply` is a boolean input, and a boolean is not a string: `inputs.apply == 'true'` is
  # false for every value (the runner coerces the boolean to a number and the string to NaN), so a dispatch
  # could never write. The schedule term is what makes an unattended run write.
  assert_contains "$(cat "$file")" 'inputs.apply == true' "the apply input is compared as the boolean it is"
  assert_not_contains "$(cat "$file")" "inputs.apply == 'true'" "the apply input is not compared as a string"
  assert_contains "$(cat "$file")" "github.event_name == 'schedule'" "a scheduled run writes"

  out=$(grep -n 'guard.sh\|run.sh --due' "$file")
  assert_contains "$out" "guard.sh" "the guard runs"
  [ "$(printf '%s\n' "$out" | sed -n '1p' | cut -d: -f1)" -lt "$(printf '%s\n' "$out" | sed -n '2p' | cut -d: -f1)" ] ||
    fail "the guard does not precede the runner"

  [ -e "$SENSORS_REPO_ROOT/.github/CODEOWNERS" ] || fail "a pipeline change needs an owner's review"
  grep -q '/.github/workflows/' "$SENSORS_REPO_ROOT/.github/CODEOWNERS" ||
    fail "CODEOWNERS does not cover the workflow directory"
}

# The report is gated on the record like the rows (issue #1467): a commit with no build artifact skips every
# row, so an ungated report counted rows nothing had selected and went red by construction. The dispatch
# that spends the unmeasured rows is gated on the same record (the recorded answer A on the item).
case_workflow_theReportIsGatedOnTheRecord() {
  local file report_gate dispatch_gate steps
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"

  report_gate=$(awk '
    /^ +- name: / { name = $0 }
    /^ +if: / && name ~ /Report the rows/ { print $0 }
  ' "$file")
  [ -n "$report_gate" ] || fail "the report step carries no if: gate"
  assert_contains "$report_gate" "steps.record.outputs.ready == 'true'" \
    "the report runs only when the record was read: $report_gate"

  steps=$(awk '
    /^ +- name: / { name = $0; gate = "" }
    /^ +if: / { gate = $0 }
    /run: bash tools\/sensors\/run\.sh --unmeasured/ { printf "%s\t%s\n", name, gate }
  ' "$file")
  [ "$(printf '%s\n' "$steps" | grep -c .)" = "1" ] ||
    fail "the pipeline carries one dispatch-only step that selects the unmeasured rows: $steps"
  dispatch_gate=$(printf '%s\n' "$steps" | cut -f2)
  assert_contains "$dispatch_gate" "steps.record.outputs.ready == 'true'" \
    "the unmeasured-row dispatch is gated on the record: $dispatch_gate"
  assert_contains "$dispatch_gate" "workflow_dispatch" \
    "the unmeasured-row step runs only on a dispatch: $dispatch_gate"
  assert_contains "$dispatch_gate" "inputs.apply == true" \
    "and only when the dispatch asked to write: $dispatch_gate"
}

case_workflow_theScanRecordIsFetchedBeforeItsRowRuns() {
  # A row reads a file, so the file has to be in the tree before the row is selected — and the scan's record
  # exists only once the scan of *this commit* has finished, which is minutes after the build's. The fetch
  # step reports the three ready-nesses apart (`ready` for the build's record, `scan-ready` for the scan's and
  # `findings-ready` for the findings record beside it), and the scan's row runs on the second alone: a tick
  # that read too early selects no row and reports no failed check (spec `backlog-sensors`, "A pipeline outside
  # the build publishes its own record").
  local file sonar fetch_block scan_block input artifact
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  sonar="$SENSORS_REPO_ROOT/.github/workflows/sonar.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"
  [ -f "$sonar" ] || fail "the scan workflow has no file"

  fetch_block=$(awk "/- name: Fetch this commit.s build record/ { inside = 1; next }
                     inside && /^[[:space:]]*- name:/ { inside = 0 } inside" "$file")
  [ -n "$fetch_block" ] || fail "no step fetches this commit's record"

  # The records are fetched under the names the workflows that publish them use — the scan's two, and the build's
  # inventory beside them (the `vulnerability-*` rows measure the SBOM the build uploads, so a tick that fetched
  # no SBOM would select no row and read a report of nothing) — three names, so a rename on either side is a red
  # case rather than a row that silently reads nothing.
  assert_contains "$fetch_block" "--workflow sonar.yml" "the fetch does not ask the scan workflow"
  assert_contains "$fetch_block" "--workflow build.yml" "the fetch does not ask the build for its inventory"
  artifact=$(printf '%s\n' "$fetch_block" | grep -o -- '--artifact [A-Za-z0-9_.-]*' | awk '{ print $2 }')
  assert_contains "$artifact" "scan-inputs" "the fetch asks for the scan's result record"
  assert_contains "$artifact" "sonar-findings" "the fetch asks for the scan's findings record"
  assert_contains "$artifact" "naviveylin-sbom" "the fetch asks for the build's inventory record"
  assert_eq "3" "$(printf '%s\n' "$artifact" | grep -c .)" "the scan's two records and the build's inventory are all fetched"
  assert_contains "$fetch_block" "scan-ready" "the fetch reports whether the scan's record exists yet"
  sonar_upload=$(awk '
    function flush() { if (body ~ /name: scan-inputs/) printf "%s", body; body = "" }
    /^[[:space:]]*- name:/ { flush(); body = $0 "\n"; next }
    { if (body != "") body = body $0 "\n" }
    END { flush() }' "$sonar")
  [ -n "$sonar_upload" ] || fail "the scan workflow publishes no 'scan-inputs' artifact"
  case "$(printf '%s\n' "$sonar_upload" | grep -E '^[[:space:]]*if:' | head -1)" in
    *'always()'*) ;;
    *) fail "the scan's artifact is not published on 'always()', so a red scan publishes nothing" ;;
  esac

  # The row is selected on its own ready-ness, and only for the record path it declares.
  scan_block=$(awk "/- name: Run the scan.s condition row/ { inside = 1; next }
                    inside && /^[[:space:]]*- name:/ { inside = 0 } inside" "$file")
  [ -n "$scan_block" ] || fail "no step runs the scan's condition row"
  assert_contains "$scan_block" "steps.record.outputs.ready == 'true'" "the row still waits for the build's record"
  assert_contains "$scan_block" "steps.record.outputs.scan-ready == 'true'" \
    "the row is selected only once a completed scan carries its record"
  assert_contains "$scan_block" "--rows broken-scan" "the step runs the scan's row"
  assert_contains "$scan_block" 'run.sh --due' "the row is selected by the tick's window"
  assert_eq "1" "$(grep -c -- '--rows broken-scan' "$file")" "no second step runs the row without the record"

  # The wait itself, not the word: the fetch tells "no completed scan of this commit carries the record yet"
  # from "cannot tell", writes its own readiness as false in the first case, and fails the tick in the second,
  # so an unfinished scan selects no row and reports no failed check (spec `backlog-sensors`, "An unfinished
  # scan selects no row").
  assert_contains "$fetch_block" '[ "$status" -eq 3 ]' "the fetch separates 'not ready' from 'cannot tell'"
  assert_contains "$fetch_block" 'scan-ready=false' "an unfinished scan is recorded as not ready"
  assert_contains "$fetch_block" 'exit "$status"' "a fetch that cannot tell still fails the tick"

  input=$(jq -r '.rows[] | select(.id == "broken-scan") | .input' "$SENSORS_ENGINE/sensors.json")
  [ -n "$input" ] || fail "the registry declares no broken-scan row"
  assert_contains "$(cat "$sonar")" "$input" "the scan workflow publishes the path the row declares"
}

# The interval is not a constant the engine assumes: the pipeline declares its lower bound, the previous
# tick's start time, so a tick GitHub skipped leaves its minutes in the next tick's interval (#256).
case_workflow_theTickDeclaresItsWindow() {
  local workflow steps total declared prev_query
  workflow="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$workflow" ] || fail "no sensor pipeline file"

  # Every scheduled invocation of the runner names the interval it selects over, and the interval's lower
  # bound is the previous tick's start time rather than the tick's own minute.
  steps=$(grep '^[[:space:]]*run: .*run\.sh --due' "$workflow" || true)
  total=$(printf '%s\n' "$steps" | grep -c . || true)
  [ "$total" -ge 1 ] || fail "no scheduled tick runs the runner"
  declared=$(printf '%s\n' "$steps" | grep -c -- '--since "\$SENSORS_SINCE"' || true)
  assert_eq "$total" "$declared" \
    "every scheduled tick passes --since the previous tick's start time"

  # The workflow obtains that start time from its own run history, with a fallback of the schedule's own
  # cadence when there is no previous run.
  prev_query=$(grep -n 'gh run list' "$workflow" || true)
  [ -n "$prev_query" ] || fail "the workflow does not read the previous run's start time"
  grep -q 'SENSORS_SINCE' "$workflow" ||
    fail "the workflow does not pass the previous tick's start time to the runner"
}

# ----------------------------------------------------------------------------- 7. the engine's portability

case_sensors_engineNamesNoProjectValue() {
  local hits rows commands
  hits=$(grep -rn 'broken-main\|pr-conflicts\|gradlew\|NaviVeylin\|Framstag' \
    "$SENSORS_ENGINE/run.sh" "$SENSORS_ENGINE/lib.sh" "$SENSORS_ENGINE/guard.sh" "$SENSORS_ENGINE/report.sh" 2>/dev/null || true)
  assert_empty "$hits" "the engine names no project value"

  # every row's command comes from the registry, and every command the registry names exists
  commands=$(jq -r '.rows[].cmd' "$SENSORS_ENGINE/sensors.json")
  [ -n "$commands" ] || fail "the registry declares no command"
  while IFS= read -r command; do
    [ -e "$SENSORS_REPO_ROOT/$command" ] || fail "the registry names a command that does not exist: $command"
    assert_not_contains "$(cat "$SENSORS_ENGINE/run.sh")" "$command" "the runner hard-codes $command"
  done <<< "$commands"

  # the repository and the allowlist come from the profile, read by the tooling that owns it
  assert_contains "$(cat "$SENSORS_ENGINE/guard.sh")" 'policy.sh' "the guard asks the tooling's gate"
  assert_contains "$(cat "$SENSORS_ENGINE/conditions/pr-conflicts.sh")" 'SENSORS_PROFILE' "the allowlist is read from the profile"
  rows=$(jq -r '.rows | length' "$SENSORS_ENGINE/sensors.json")
  [ "$rows" -ge 6 ] || fail "the registry declares fewer rows than the change's four metrics and two conditions"

  # No deletion anywhere: a mistaken or subverted check can close, and cannot destroy.
  hits=$(grep -rn 'issue delete\|graphql' "$SENSORS_ENGINE" "$SENSORS_ISSUES_ENGINE/reopen.sh" \
    --exclude-dir=tests 2>/dev/null || true)
  assert_empty "$hits" "no check can delete an issue"
}

# ----------------------------------------------------------------------------- 8. the red build, and the credential

# The rows a *red* build's record must not reach: the build's own outputs (the timing, the package, the
# coverage) are the record rows' inputs, and a build that did not succeed cannot produce them. This case
# holds both halves — the pipeline's own gates, and what the pipeline's own commands then do.
case_workflow_aRedRecordRunsNoRecordRow() {
  local file steps record_step scan_step findings_step other_step declared selected
  local record_rows scan_rows findings_rows other_rows
  local dir out status hits
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"

  # Each row step with the gate that stands above it: the record rows wait for a conclusion of `success`,
  # the other rows do not (a red build is exactly what one of them reports) — the analysis rows wait for
  # the findings record's own readiness, because that record is a second artifact of the scan's pipeline — and
  # the inventory rows are a fifth family, gated on the SBOM's readiness because that is the artifact their
  # report is measured from.
  steps=$(awk '
    /^ +- name: / { gate = "" }
    /^ +if: / { gate = $0 }
    /run: bash tools\/sensors\/run\.sh --due .*--rows / { printf "%s\t%s\n", gate, $0 }
  ' "$file")
  assert_eq "5" "$(printf '%s\n' "$steps" | grep -c .)" "the pipeline has one row step per family of rows"

  record_step=$(printf '%s\n' "$steps" | grep "conclusion == 'success'" || true)
  scan_step=$(printf '%s\n' "$steps" | grep 'scan-ready' || true)
  findings_step=$(printf '%s\n' "$steps" | grep 'findings-ready' || true)
  other_step=$(printf '%s\n' "$steps" | grep -v "conclusion == 'success'" | grep -v 'scan-ready' \
    | grep -v 'findings-ready' || true)
  [ -n "$record_step" ] ||
    fail "the rows that read the build's own outputs are not gated on a record a successful build published"
  [ -n "$scan_step" ] || fail "no row step waits for the scan's own record (the scan is a pipeline of its own)"
  [ -n "$findings_step" ] || fail "no row step waits for the findings record the scan publishes beside its own"
  [ -n "$other_step" ] || fail "no row step runs for a record the build did not complete successfully"

  # Every row step names the rows it selects, so what runs for a red record is a decision in the file
  # rather than "everything whose cadence is due".
  hits=$(grep -n 'run\.sh --due' "$file" | grep -v -- '--rows' || true)
  assert_empty "$hits" "a row step selects every due row, so a red build's record reaches a row that reads it"

  # The lists are the registry's rows: one home for which check exists, and the file's steps must cover it
  # exactly once — a row added to the registry and left out of every step would otherwise never run.
  record_rows=$(printf '%s' "$record_step" | sed -n 's/.*--rows \([^ ]*\).*/\1/p')
  scan_rows=$(printf '%s' "$scan_step" | sed -n 's/.*--rows \([^ ]*\).*/\1/p')
  findings_rows=$(printf '%s' "$findings_step" | sed -n 's/.*--rows \([^ ]*\).*/\1/p')
  other_rows=$(printf '%s' "$other_step" | sed -n 's/.*--rows \([^ ]*\).*/\1/p')
  [ -n "$record_rows" ] || fail "the record rows' step names no rows"
  [ -n "$scan_rows" ] || fail "the scan's row step names no rows"
  [ -n "$findings_rows" ] || fail "the analysis rows' step names no rows"
  [ -n "$other_rows" ] || fail "the other rows' step names no rows"
  declared=$(jq -r '.rows[].id' "$SENSORS_ENGINE/sensors.json" | sort)
  selected=$(printf '%s\n%s\n%s\n%s\n' "$(printf '%s' "$record_rows" | tr ',' '\n')" \
    "$(printf '%s' "$scan_rows" | tr ',' '\n')" \
    "$(printf '%s' "$findings_rows" | tr ',' '\n')" \
    "$(printf '%s' "$other_rows" | tr ',' '\n')" | grep -v '^$' | sort)
  assert_eq "$declared" "$selected" "the steps select every declared row"
  assert_eq "$(printf '%s\n' "$selected" | sort -u)" "$selected" "no row is selected by two steps"

  # The pipeline's own commands, run against the record a red build publishes: the result record alone
  # (the publisher always writes that one), in a tree that has the tools the pipeline runs.
  dir=$(scratch)
  cp -R "$SENSORS_REPO_ROOT/tools" "$dir/tools"
  # The rows this step runs include the three that read the forge (issue #1179), and a forge with nothing to say is
  # an empty list rather than an unreadable one: the stub answers `[]` and each row reads clear.
  printf '[]' > "$dir/tools/issues/tests/fixtures/prs.json"
  printf '[]' > "$dir/tools/issues/tests/fixtures/runs.json"
  mkdir -p "$dir/app/build"
  printf '{"job":"build","case":"apk","result":"failure"}\n' > "$dir/app/build/gate-result.json"
  git -C "$dir" init -q -b main >/dev/null 2>&1 || fail "could not create the throwaway repository"
  git -C "$dir" add -A >/dev/null 2>&1 || fail "could not stage the throwaway repository"
  git -C "$dir" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm init >/dev/null 2>&1 ||
    fail "could not record the throwaway repository's first state"

  # What the pipeline does issue: the other rows — and the build's redness reaches the tracker as that one
  # row's verdict, so the run exits 0 with nothing written to the tracker for the failed build. The forge is the
  # copy this case carries, because the three rows that read it answer from `prs.json` and `runs.json` and a
  # fixture the repository does not carry is a forge the stub cannot answer for (issue #1179).
  out=$(cd "$dir" && GH_STUB_DIR="$dir/tools/issues/tests/fixtures" \
    bash tools/sensors/run.sh --due --rows "$other_rows" --now 2026-10-18T00:00:00Z 2>&1)
  status=$?
  assert_eq "0" "$status" "the rows a red build does not touch run green: $out"
  assert_contains "$out" "broken-main" "the failing build is reported as the row whose verdict it is"
  assert_not_contains "$out" "verdict=error" "no row reports a failed check for the red build"

  # What it does not, and why: the same record through the record rows is the defect this change removes —
  # a row that cannot read the build's output reports a failed check, so the pipeline must not issue it.
  out=$(cd "$dir" && GH_STUB_DIR="$SENSORS_REPO_ROOT/tools/issues/tests/fixtures" \
    bash tools/sensors/run.sh --due --rows "$record_rows" --now 2026-10-18T03:00:00Z 2>&1)
  status=$?
  assert_eq "8" "$status" "a record row over a red build's record reports a failed check: $out"
  assert_contains "$out" "verdict=error" "that row's third outcome is what the gate above keeps off the run"
}

# The credential the pipeline runs with is a repository secret, so the permissions it must be created with
# have one live home — and every `gh` verb a declared row's command calls must be inside them.
case_sensors_theDocumentedCredentialCoversEveryDeclaredRow() {
  local doc scope registry command verb need
  # §9 moved to `guidelines/BacklogTooling.md` when the backlog corpus was split (its "Checks" section);
  # `guidelines/Backlog.md` now ends at §7, so reading it left this scope empty and the case red.
  doc="$SENSORS_REPO_ROOT/guidelines/BacklogTooling.md"
  registry="$SENSORS_ENGINE/sensors.json"
  [ -f "$doc" ] || fail "the checks' doctrine has no file"

  # §9 owns the checks' doctrine, so the scope its credential is created with is stated there: Issues is
  # what files, annotates and closes an issue, Pull requests is what a row that lists pull requests needs.
  scope=$(awk '/^## 9\./ { inside = 1 } /^## 10\./ { inside = 0 } inside' "$doc")
  [ -n "$scope" ] || fail "guidelines/BacklogTooling.md §9 could not be read"
  assert_contains "$scope" "Issues: Read and write" "the doctrine does not name the tracker's write scope"
  assert_contains "$scope" "Pull requests: Read" "the doctrine does not name the scope the pull-request row needs"

  while IFS= read -r command; do
    [ -n "$command" ] || continue
    [ -f "$SENSORS_REPO_ROOT/$command" ] || fail "the registry names a command that does not exist: $command"
    while IFS= read -r verb; do
      [ -n "$verb" ] || continue
      case "$verb" in
        pr) need="Pull requests" ;;
        issue|label) need="Issues" ;;
        *) continue ;;
      esac
      assert_contains "$scope" "$need" \
        "$command calls 'gh $verb', and the documented scope does not name '$need'"
    done < <(grep -o 'gh [a-z][a-z-]*' "$SENSORS_REPO_ROOT/$command" 2>/dev/null | awk '{ print $2 }' | sort -u)
  done <<< "$(jq -r '.rows[].cmd' "$registry")"
}

# ----------------------------------------------------------------------------- 9. the spend row

# One loop item's event stream in the shape `tools/pi-child-events.sh` keeps: a worker session whose turns read
# the paths it is handed, one read per turn, the first turn carrying the item's day. The fixture is arithmetic
# rather than a recording, so every share a case asserts is counted from the reads it names here.
loop_item_stream() { # <file> <first-turn-epoch-ms> <path>…
  local file="$1" ms="$2" id=0 path
  shift 2
  {
    printf '{"type":"session","version":3,"id":"s1","timestamp":%s}\n' "$ms"
    printf '{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"worker-prompt.md"}]}}\n'
    for path in "$@"; do
      id=$((id + 1)); ms=$((ms + 1000))
      printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":10,"cacheRead":17000,"cacheWrite":0,"cost":{"total":0}},"durationMs":10,"timestamp":%s,"content":[{"type":"toolCall","id":"c%s","name":"ctx_read","arguments":{"path":"%s"}}]},"toolResults":[{"toolCallId":"c%s","toolName":"ctx_read","content":[{"type":"text","text":"x"}]}]}\n' \
        "$ms" "$id" "$path" "$id"
    done
  } > "$file"
}

# The spend row is one ratio, never a total: an item's price and the number of items a day carries move for
# unrelated reasons, so a total fires on a quiet week and stays silent through a real regression. The share of
# file reads that repeated a path the session already had is the number that moved while neither of those did.
# Its count is `tools/loop-spend.py`'s own and its bound is the row's (issue #690).
case_sensors_loopSpendRow() {
  local dir row out findings status hits bound
  row=$(jq -c '.rows[] | select(.id == "loop-spend")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no loop-spend row"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "the row fires above its bound"
  assert_eq '["kind"]' "$(jq -c '.fingerprint.fields' <<< "$row")" "the condition's identity is the row's field"
  assert_eq "improvement" "$(jq -r '.class' <<< "$row")" "the row files an improvement"
  bound=$(jq -r '.threshold' <<< "$row")

  # Four reads of one path: three of them a repeat of what the session already had, so the share is 75 %.
  dir=$(scratch)
  mkdir -p "$dir/archive/900"
  loop_item_stream "$dir/archive/900/events.jsonl" "$(( $(date -u +%s) * 1000 ))" \
    guidelines/A.md guidelines/A.md guidelines/A.md guidelines/A.md
  out=$(cd "$SENSORS_REPO_ROOT" && SENSORS_ID=loop-spend SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_INPUT="$dir/archive" SENSORS_THRESHOLD="$bound" SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/loop-spend.sh" 2>&1)
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"measurement":"75.0"' "the measurement is the share of reads that repeated one"
  assert_contains "$findings" '"verdict":"violation"' "a share above the bound is that one condition"
  assert_contains "$findings" '"kind":"duplicate-read-share"' "the condition's identity is the ratio's own"

  # The bound is the row's, not the script's: raising it above the same archive's share turns the verdict over
  # without touching the stream.
  out=$(cd "$SENSORS_REPO_ROOT" && SENSORS_ID=loop-spend SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_INPUT="$dir/archive" SENSORS_THRESHOLD="$((bound + 20))" SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/loop-spend.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"measurement":"75.0"' "the same archive measures the same share"
  assert_contains "$findings" '"verdict":"clear"' "a share inside the bound is no condition"
  hits=$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/metrics/loop-spend.sh" || true)
  assert_empty "$hits" "the script holds no threshold constant"
  assert_contains "$(cat "$SENSORS_ENGINE/metrics/loop-spend.sh")" 'SENSORS_THRESHOLD' \
    "the bound comes from the row"

  # An archive whose items all fall outside the window is a named absence, never a zero: a ratio of no reads is
  # undefined, and a zero would read as the calmest possible week.
  mkdir -p "$dir/old/901"
  loop_item_stream "$dir/old/901/events.jsonl" "$(( ($(date -u +%s) - 30 * 86400) * 1000 ))" \
    guidelines/A.md guidelines/A.md
  out=$(cd "$SENSORS_REPO_ROOT" && SENSORS_ID=loop-spend SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_INPUT="$dir/old" SENSORS_THRESHOLD="$bound" SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/loop-spend.sh" 2>&1)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"measurement":"no-items"' "an item outside the window is not measured: $out"
  assert_not_contains "$findings" '75.0' "the window excludes the old item's reads"
}

# The archive is machine-local (`.pi/` is not committed), so an environment without it has nothing to read. That
# is not "the check determined nothing": it is the state such an environment is in every run, and the third
# outcome would keep the run red for a fact that says nothing about the loop. The row states the absence instead,
# under an identity of its own — recorded on the row's record, and able to neither file a condition nor clear the
# ratio's (issue #690).
case_sensors_loopSpendReportsItsAbsenceWithoutFilingOrClosing() {
  local dir log out findings status fp
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  fp=$(fingerprint_of kind duplicate-read-share)
  # An open condition on the ratio, with the counters a run records: an absence must not reach it at all.
  issues_fixture "$dir" "[$(issue_record 111 OPEN "" loop-spend \
    "$(printf 'body\n<!-- fingerprint: %s -->\n<!-- occurrence: 1 -->\n<!-- violation-run: 1 -->\n<!-- clear-run: 0 -->' "$fp")")]"

  # The runner's half comes first, because it is the property that matters: an absent archive neither files a
  # condition nor reaches the open one — it is recorded on the row's record and nowhere else.
  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only loop-spend --apply --input "$dir/no-such-archive" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run over an absent archive succeeds: $out"
  assert_eq "0" "$(condition_creates "$log")" "an absent archive files no condition"
  assert_eq "1" "$(record_creates "$log")" "it is recorded on the row's record instead"
  assert_eq "0" "$(recorded "$log" 'issue close')" "an absent archive closes nothing"
  assert_eq "0" "$(recorded "$log" 'issue comment 111')" "it does not annotate the open condition"
  assert_eq "0" "$(recorded "$log" 'issue edit 111')" "it does not move the open condition's counters"

  findings=$(cd "$SENSORS_REPO_ROOT" && SENSORS_ID=loop-spend SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_INPUT="$dir/no-such-archive" SENSORS_THRESHOLD=60 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/loop-spend.sh" 2>/dev/null)
  assert_contains "$findings" '"measurement":"no-archive"' "no archive is named as the absence it is"
  assert_contains "$findings" '"verdict":"clear"' "an absent stream reports no condition"
  assert_contains "$findings" '"kind":"stream-absent"' "the absence carries an identity of its own"
  assert_not_contains "$findings" "$fp" "the absence is not the ratio's identity"

  # A stream that exists and cannot be read is a broken check, not an absence: that is the third outcome, and
  # nothing may read it as a cleared condition. A directory where the stream should be is unreadable by
  # construction, which is what a truncated or wrongly-shaped stream looks like to the tool.
  mkdir -p "$dir/broken/900/events.jsonl"
  findings=$(cd "$SENSORS_REPO_ROOT" && SENSORS_ID=loop-spend SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_INPUT="$dir/broken" SENSORS_THRESHOLD=60 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/loop-spend.sh" 2>&1)
  assert_contains "$(printf '%s\n' "$findings" | grep '^{' || true)" '"verdict":"error"' \
    "a stream that cannot be read fails the check: $findings"

  # Items in the window with no read to divide by: the ratio is undefined, and an undefined ratio is not 0 %.
  mkdir -p "$dir/noread/902"
  printf '%s\n' \
    '{"type":"session","version":3,"id":"s1","timestamp":1792990800000}' \
    '{"type":"message_start","message":{"role":"user","content":[{"type":"text","text":"worker-prompt.md"}]}}' \
    '{"type":"turn_end","message":{"role":"assistant","usage":{"input":0,"output":10,"cacheRead":17000,"cacheWrite":0,"cost":{"total":0}},"durationMs":10,"timestamp":'"$(( $(date -u +%s) * 1000 ))"',"content":[]},"toolResults":[]}' \
    > "$dir/noread/902/events.jsonl"
  findings=$(cd "$SENSORS_REPO_ROOT" && SENSORS_ID=loop-spend SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_INPUT="$dir/noread" SENSORS_THRESHOLD=60 SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/loop-spend.sh" 2>&1)
  assert_contains "$(printf '%s\n' "$findings" | grep '^{' || true)" '"measurement":"no-reads"' \
    "no read to divide by is a named absence, not a zero: $findings"
}

# --------------------------------------------------------------------------- the analysis's findings
#
# The fixture record is the analysis of 2026-11-04 that the change was decided by: 83 open findings over 11
# rules — reliability 3 rules at MEDIUM or above, maintainability 8 at HIGH — and 2.3 % duplicated lines over
# 42 853 ncloc (`design.md` D7). Every case measures against it, so the rows' contract is asserted on those
# numbers rather than on invented ones.
sonar_findings() { printf '%s\n' "$SENSORS_FIXTURES/sonar-findings.json"; }

# One analysis row's findings, run the way `run.sh` runs it: the row's own environment, the fixture record as
# the input. The record is the only thing a case varies.
sonar_row() { # <reliability|maintainability|duplication> <threshold> [<input>] [<conditions>]
  local metric="$1" threshold="$2" input="${3:-$(sonar_findings)}" conditions="${4:-[]}"
  ( cd "$SENSORS_REPO_ROOT" && SENSORS_ID="sonar-$metric" SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_THRESHOLD="$threshold" SENSORS_INPUT="$input" SENSORS_CONDITIONS="$conditions" \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/sonar-$metric.sh" 2>&1 )
}

case_sensors_oneRuleIsOneCondition() {
  local out findings
  out=$(sonar_row reliability 0)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)

  # One rule is one condition, not one per finding: the analysis's 9 reliability findings are 3 items.
  assert_eq "3" "$(printf '%s\n' "$findings" | grep -c '"verdict":"violation"')" \
    "three rules at the floor are three conditions, not nine findings: $out"
  assert_contains "$findings" '"rule":"java:S2095"' "the resource-leak rule is a condition"
  assert_contains "$findings" '"measurement":"6"' "its measurement is the six findings it holds"
  assert_contains "$findings" '"rule":"java:S8786"' "the second blocker rule is its own condition"
  assert_contains "$findings" '"measurement":"2"' "with its own count"
  assert_contains "$findings" '"rule":"kotlin:S6218"' "the MEDIUM rule is at the floor, so it is a condition"
  assert_contains "$findings" '"measurement":"1"' "and it measures one finding"
  # The text names the files, so an item says where the rule is.
  assert_contains "$findings" 'BasemapManager.java' "the condition's text names the files it holds"
  # Severity is the filter: a rule below the floor is not a condition, whatever its count.
  assert_not_contains "$findings" 'java:S1192' "a LOW finding is below the reliability floor: $out"
  # The identity is the rule and only the rule — this is what an issue's anchor is derived from.
  assert_contains "$findings" "\"fingerprint\":\"$(fingerprint_of rule java:S2095)\"" \
    "the condition's identity is the rule"
}

# The title is what a reader sees in the tracker's list, and one row files one item per rule: a title that is
# the same sentence for every rule makes eight items read as one repeated item, so the list says nothing until
# every body is opened. The title names the rule the item finishes, and the claim keeps the count and the
# files — a count in the name would stop being true the first time the rule shrank.
case_sensors_aConditionTitleNamesItsRule() {
  local out findings titles distinct
  out=$(sonar_row maintainability 0)
  findings=$(printf '%s\n' "$out" | grep '^{' | grep '"verdict":"violation"' || true)
  titles=$(printf '%s\n' "$findings" | sed -n 's/.*"title":"\([^"]*\)".*/\1/p')
  distinct=$(printf '%s\n' "$titles" | sort -u | grep -c .)

  assert_eq "8" "$(printf '%s\n' "$titles" | grep -c .)" \
    "eight rules at the floor are eight titled conditions: $out"
  assert_eq "$(printf '%s\n' "$titles" | grep -c .)" "$distinct" \
    "no two conditions of one row share a title, or the tracker's list cannot be read: $out"
  assert_contains "$titles" 'kotlin:S3776' "the title names the rule its item finishes"
  # The name is the rule and the row's sentence and nothing else: a rule that shrinks keeps its item, so a count
  # in the title would be a number that stopped being true.
  assert_eq "" "$(printf '%s\n' "$titles" | grep -vE '^[A-Za-z]+:S[0-9]+: maintainability findings at or above the floor$' || true)" \
    "every title is exactly the rule and the row's sentence — no count, no files: $titles"
  assert_contains "$findings" 'kotlin:S3776 holds 49 open finding(s) at HIGH or above: app/src/main/kotlin/com/naviveylin/favourites/FavouritesViewModel.kt' \
    "the claim still carries the count and the paths, so the detail did not move into the name"

  out=$(sonar_row reliability 0)
  findings=$(printf '%s\n' "$out" | grep '^{' | grep '"verdict":"violation"' || true)
  titles=$(printf '%s\n' "$findings" | sed -n 's/.*"title":"\([^"]*\)".*/\1/p')
  distinct=$(printf '%s\n' "$titles" | sort -u | grep -c .)

  assert_eq "3" "$(printf '%s\n' "$titles" | grep -c .)" \
    "three rules at the floor are three titled conditions: $out"
  assert_eq "$(printf '%s\n' "$titles" | grep -c .)" "$distinct" \
    "the reliability row's titles are distinct too: $out"
  assert_contains "$titles" 'java:S2095' "the reliability title names its rule"
  assert_eq "" "$(printf '%s\n' "$titles" | grep -vE '^[A-Za-z]+:S[0-9]+: reliability findings at or above the floor$' || true)" \
    "every reliability title is exactly the rule and the row's sentence: $titles"
}

case_sensors_aShrinkingRuleKeepsItsItem() {
  local dir shrunken out findings fp
  dir=$(scratch)
  shrunken="$dir/shrunken.json"
  # The same rule, after three findings were fixed: the record still carries it, with 3 instead of 49.
  jq '.issues |= ([.[] | select(.rule != "kotlin:S3776")]
                  + ([.[] | select(.rule == "kotlin:S3776")][:3]))' "$(sonar_findings)" > "$shrunken"

  fp=$(fingerprint_of rule kotlin:S3776)
  out=$(sonar_row maintainability 0 "$shrunken" \
    '[{"state":"OPEN","condition":{"rule":"kotlin:S3776"}}]')
  findings=$(printf '%s\n' "$out" | grep '^{' || true)

  assert_contains "$findings" "\"fingerprint\":\"$fp\"" \
    "the shrunken rule is the same item: fingerprint $fp ($out)"
  assert_contains "$findings" '"measurement":"3"' "the item records the smaller number"
  assert_contains "$findings" '"verdict":"violation"' "a shrinking rule that is not gone is still a condition"
  assert_eq "1" "$(printf '%s\n' "$findings" | grep -c "\"fingerprint\":\"$fp\"")" \
    "one item, not a closed one and a refiled one"
  assert_not_contains "$findings" "\"fingerprint\":\"$fp\"[^}]*\"verdict\":\"clear\"" "it is not closed"
}

case_sensors_aClearedRuleClosesItsItem() {
  local dir cleared out findings fp
  dir=$(scratch)
  cleared="$dir/cleared.json"
  jq '.issues |= [.[] | select(.rule != "java:S8786")]' "$(sonar_findings)" > "$cleared"

  fp=$(fingerprint_of rule java:S8786)
  out=$(sonar_row reliability 0 "$cleared" \
    '[{"state":"OPEN","condition":{"rule":"java:S8786"}}]')
  findings=$(printf '%s\n' "$out" | grep '^{' || true)

  # The reported condition is closed under the identity its own issue carries: no finding of the rule remains,
  # so the row reports zero for that rule rather than falling through to the row-level clear.
  assert_contains "$findings" "\"fingerprint\":\"$fp\"" "the cleared condition names the issue it owns ($out)"
  assert_contains "$findings" '"measurement":"0"' "the clearing measurement is zero"
  assert_contains "$findings" '"verdict":"clear"' "a rule with no finding left is a cleared condition"
  assert_not_contains "$findings" '"rule":"none"' "a cleared condition is not the row-level clear"
}

case_sensors_severityIsNotTheIdentity() {
  local dir raised out findings fp medium high
  dir=$(scratch)
  raised="$dir/raised.json"
  # The same rule after a server-side profile change: its reliability impact is now HIGH.
  jq '(.issues[] | select(.rule == "kotlin:S6218") | .severity) |= "HIGH"' "$(sonar_findings)" > "$raised"

  fp=$(fingerprint_of rule kotlin:S6218)
  medium=$(sonar_row reliability 0 | grep '^{' | grep 'kotlin:S6218' || true)
  high=$(sonar_row reliability 0 "$raised" | grep '^{' | grep 'kotlin:S6218' || true)
  assert_contains "$medium" "\"fingerprint\":\"$fp\"" "the MEDIUM rule's identity is the rule"
  assert_contains "$high" "\"fingerprint\":\"$fp\"" "the HIGH rule is the same item, not a second one"
  assert_contains "$high" 'HIGH' "the item's text carries the current severity"
  assert_not_contains "$high" 'MEDIUM' "the text does not carry the old severities"
  [ -n "$medium" ] && [ -n "$high" ] || fail "the rule is a condition at both severities: $medium$high"
}

case_sensors_theAnalysisRowsDeclareNoFilingCap() {
  local registry rows default out findings
  registry="$SENSORS_ENGINE/sensors.json"
  rows=$(jq -c '[.rows[] | select(.id | test("^sonar-"))]' "$registry")
  assert_eq "3" "$(jq 'length' <<< "$rows")" "the three analysis rows are declared"
  # A cap below the number of kinds the analysis reports would relegate conditions instead of preventing them,
  # and the registry's default is never reached: so no analysis row declares one (design D7).
  assert_eq "0" "$(jq '[.[] | select(has("maxFilings"))] | length' <<< "$rows")" \
    "no analysis row declares a filing cap of its own"
  default=$(jq -r '.maxFilings' "$registry")
  assert_eq "10" "$default" "the registry's default bound"
  assert_eq "8" "$(sonar_row maintainability 0 | grep '^{' | grep -c '"verdict":"violation"')" \
    "the kinds the analysis reports are below the default"

  # Every registry fact the three rows were decided by, so a re-declared row is a red case rather than a
  # silently different check.
  assert_eq "bug improvement improvement" \
    "$(jq -r '[.[].class] | join(" ")' <<< "$rows")" "the reliability row files a bug, the other two improvements"
  assert_eq "1 2 2" "$(jq -r '[.[].consecutive] | join(" ")' <<< "$rows")" "the consecutive counts are 1/2/2"
  assert_eq "0 0 2.5" "$(jq -r '[.[].threshold] | join(" ")' <<< "$rows")" "the bounds are 0/0/2.5"
  assert_eq "rule rule project" "$(jq -r '[.[].fingerprint.fields | join("+")] | join(" ")' <<< "$rows")" \
    "the two quality rows' identity is the rule, duplication's is the project"
  assert_eq "code-quality code-quality code-quality" "$(jq -r '[.[].category] | join(" ")' <<< "$rows")" \
    "all three carry the vocabulary's code-quality value"
  assert_eq "sonar-findings.json sonar-findings.json sonar-findings.json" \
    "$(jq -r '[.[].input] | join(" ")' <<< "$rows")" "all three read the scan's findings record"

  # …and the registry's own row check accepts them, which is what the run's guard asks before any row runs.
  out=$(cd "$SENSORS_REPO_ROOT" && bash -c '
    source "$SENSORS_ENGINE/lib.sh"
    sensors_resolve
    for id in sonar-reliability sonar-maintainability sonar-duplication; do
      sensors_row_problems "$(sensors_row "$id")"
    done' 2>&1)
  assert_empty "$out" "every analysis row is complete and its category is in the vocabulary: $out"
}

case_sensors_aMultipliedKindSetIsListed() {
  local dir log multiplied out status summary
  dir=$(scratch); log="$dir/calls.log"; : > "$log"
  issues_fixture "$dir" '[]'
  multiplied="$dir/multiplied.json"
  # A server-side rule-set change: four maintainability rules the analysis did not report, so the row now
  # carries 12 kinds where the registry's default files at most 10 in one run.
  jq '.issues += [range(4) | {rule: "kotlin:SYNTH\(.)",
                             path: "app/src/main/kotlin/com/naviveylin/synth/Synth\(.).kt",
                             quality: "MAINTAINABILITY", severity: "HIGH", message: "synthetic"}]' \
    "$(sonar_findings)" > "$multiplied"

  out=$(cd "$SENSORS_REPO_ROOT" && GH_STUB_DIR="$dir" GH_STUB_RECORD="$log" \
    sensor_engine run.sh --only sonar-maintainability --apply --input "$multiplied" 2>&1)
  status=$?
  assert_eq "0" "$status" "the run succeeds: $out"
  assert_eq "10" "$(condition_creates "$log")" "the registry's default bound files ten conditions"
  assert_eq "1" "$(summary_creates "$log")" "the two it did not file leave as one summary item"
  assert_eq "11" "$(recorded "$log" 'issue create')" "one run writes the bound plus the summary"
  assert_contains "$out" "not filed" "each condition the run did not file is reported"

  summary=$(grep -- 'issue create' "$log" | tr -d '\\' | grep -F 'filing-summary' | tail -1)
  assert_contains "$summary" "2 conditions not filed" "the summary names the count it left over"
  assert_contains "$summary" "rule=" "the summary names each unfiled condition with its own measurement"
}

case_workflow_theFindingsRecordIsFetchedBeforeItsRowsRun() {
  local file sonar fetch_block select_block artifact input
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  sonar="$SENSORS_REPO_ROOT/.github/workflows/sonar.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"
  [ -f "$sonar" ] || fail "the scan workflow has no file"

  fetch_block=$(awk "/- name: Fetch this commit.s build record/ { inside = 1; next }
                     inside && /^[[:space:]]*- name:/ { inside = 0 } inside" "$file")
  [ -n "$fetch_block" ] || fail "no step fetches this commit's record"
  assert_contains "$fetch_block" "--workflow sonar.yml --artifact sonar-findings" \
    "the findings record is fetched from the scan pipeline's own artifact"
  assert_contains "$fetch_block" "findings-ready=true" "the fetch reports the findings record's readiness"

  select_block=$(awk '/- name: Run the analysis rows/ { inside = 1; next }
                       inside && /^[[:space:]]*- name:/ { inside = 0 } inside' "$file")
  [ -n "$select_block" ] || fail "no step runs the analysis rows"
  assert_contains "$select_block" "--rows sonar-reliability,sonar-maintainability,sonar-duplication" \
    "the three rows run in one step"
  assert_contains "$select_block" "findings-ready == 'true'" "gated on the findings record's readiness"

  # The artifact carries the path the rows declare: one string, so a rename on either side is red here.
  artifact=$(awk '/- name: Publish the findings record/ { inside = 1; next }
                  inside && /^[[:space:]]*- name:/ { inside = 0 } inside' "$sonar" |
    sed -n 's/^[[:space:]]*path:[[:space:]]*//p' | head -1)
  input=$(jq -r '.rows[] | select(.id == "sonar-reliability") | .input' "$SENSORS_ENGINE/sensors.json")
  assert_eq "$input" "$artifact" "the artifact carries the path the rows declare"
}

case_workflow_theFindingsReadinessIsReportedApart() {
  local file fetch_block select_block other
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"

  fetch_block=$(awk "/- name: Fetch this commit.s build record/ { inside = 1; next }
                     inside && /^[[:space:]]*- name:/ { inside = 0 } inside" "$file")
  # Both branches are written, and the not-ready one is exit 3 alone: a scan still running is not a failed
  # check, and any other failure is this run's own.
  assert_contains "$fetch_block" "findings-ready=true" "the fetch reports a findings record that is there"
  assert_contains "$fetch_block" "findings-ready=false" "and one that is not, as not-ready"
  assert_contains "$fetch_block" 'if [ "$status" -eq 3 ]' "exit 3 is the not-ready answer, not a failure"
  # The two readinesses are two outputs of the same step, not one reused name.
  assert_eq "2" "$(printf '%s\n' "$fetch_block" | grep -c 'scan-ready=')" \
    "the scan's result record keeps its own readiness"
  assert_eq "2" "$(printf '%s\n' "$fetch_block" | grep -c 'findings-ready=')" \
    "the findings record has a readiness of its own"

  select_block=$(awk '/- name: Run the analysis rows/ { inside = 1; next }
                       inside && /^[[:space:]]*- name:/ { inside = 0 } inside' "$file")
  [ -n "$select_block" ] || fail "no step runs the analysis rows"
  assert_not_contains "$select_block" 'scan-ready' \
    "the analysis rows do not ride the result record's readiness"

  # Nothing selects an analysis row outside that one gated step: the row ids appear once in the file.
  other=$(grep -n 'sonar-reliability' "$file" | grep -v 'Run the analysis rows' || true)
  assert_eq "1" "$(grep -c 'sonar-reliability,sonar-maintainability,sonar-duplication' "$file")" \
    "one step selects the three rows ($other)"
}

# The package rows measure the structure declaration, not the tree's directories: a declared row over the bound
# is one condition whose identity is the row itself, so the issue closes on the commit that splits the row.
case_packageExtent_aPackageOverItsBoundIsOneIssue() {
  local dir out status table findings second
  dir=$(scratch)
  mkdir -p "$dir/architecture" "$dir/app/src/main/java/com/example/big" "$dir/app/src/main/java/com/example/small"
  printf 'app\tcom.example.big\tfeature\t-\t-\napp\tcom.example.small\tfeature\t-\t-\n' \
    > "$dir/architecture/structure.tsv"
  printf 'class Big1\nclass Big2\n' > "$dir/app/src/main/java/com/example/big/One.kt"
  printf 'class Big3\n' > "$dir/app/src/main/java/com/example/big/Two.java"
  printf 'class Small\n' > "$dir/app/src/main/java/com/example/small/Small.kt"
  out=$(cd "$dir" && SENSORS_ID=package-extent SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"roots":"app=app/src/main/java"}' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-extent.sh" 2>"$dir/table.txt")
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  table=$(cat "$dir/table.txt")
  assert_contains "$table" "$(printf '2\tapp\tcom.example.big')" \
    "the row over the bound is measured as its production file count"
  assert_contains "$table" "$(printf '1\tapp\tcom.example.small')" "a row under the bound is still measured"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"package":"com.example.big"' "the row over the bound is its own condition"
  assert_contains "$findings" '"measurement":"2"' "the measurement is the row's file count"
  assert_contains "$findings" '"verdict":"violation"' "a row past the bound is a violation"
  assert_not_contains "$findings" '"package":"com.example.small"' "a row inside the bound is no condition"
  assert_eq "1" "$(printf '%s\n' "$findings" | grep -c '^{')" "one row over the bound is one condition"

  # The identity is the row and not the run: a second measurement of the same tree carries the same
  # fingerprint, so the issue that carries it is found rather than duplicated.
  second=$(cd "$dir" && SENSORS_ID=package-extent SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"roots":"app=app/src/main/java"}' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-extent.sh" 2>/dev/null)
  assert_eq "$(printf '%s\n' "$findings" | jq -r '.fingerprint' 2>/dev/null | head -1)" \
    "$(printf '%s\n' "$second" | grep '^{' | jq -r '.fingerprint' 2>/dev/null | head -1)" \
    "the same row carries the same identity on the next run"

  # The bound is the row's, not the script's: retuning the check is one edit in the registry.
  assert_empty "$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/metrics/package-extent.sh" || true)" \
    "the script holds no threshold constant"
  assert_contains "$(cat "$SENSORS_ENGINE/metrics/package-extent.sh")" 'SENSORS_THRESHOLD' \
    "the bound comes from the row"

  # A declaration with no row past the bound still reaches a verdict: a row that prints nothing is read as a
  # failed check, so the clear has to be printed.
  out=$(cd "$dir" && SENSORS_ID=package-extent SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=10 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"roots":"app=app/src/main/java"}' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-extent.sh" 2>/dev/null)
  assert_contains "$out" '"verdict":"clear"' "a declaration inside the bound reports a clear: $out"
  assert_contains "$out" '"module":"none"' "the row-level clear carries the row's own identity"

  # The test roots are out of the scope: a package mirrored in the test tree counts its production files only.
  mkdir -p "$dir/app/src/test/java/com/example/small"
  for i in 1 2 3 4 5; do printf 'class SmallTest%s\n' "$i" > "$dir/app/src/test/java/com/example/small/T$i.kt"; done
  out=$(cd "$dir" && SENSORS_ID=package-extent SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{"roots":"app=app/src/main/java"}' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-extent.sh" 2>"$dir/table.txt")
  assert_contains "$(cat "$dir/table.txt")" "$(printf '1\tapp\tcom.example.small')" \
    "a package's tests are not its extent: $out"
  # The roots are the row's: an engine that named a module's directory would stop being portable, so a row
  # without them is a failed check, never a clean one.
  out=$(cd "$dir" && SENSORS_ID=package-extent SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=1 SENSORS_CONDITIONS='[]' \
    SENSORS_ROW='{}' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-extent.sh" 2>/dev/null)
  assert_contains "$out" '"verdict":"error"' "a row that names no roots cannot determine anything: $out"
  assert_contains "$out" 'no-roots' "and says which thing it lacked"
  assert_empty "$(grep -nE 'src/main/java' "$SENSORS_ENGINE/metrics/package-extent.sh" || true)" \
    "the engine names no project directory"
}

# The cohesion row's measurement is the share, and the share is the thing the bound compares: a row of three
# files with one edge is 0.667, not 2 and not 0.85.
case_packageCohesion_theLargestComponentShareIsTheMeasurement() {
  local dir out status table findings
  dir=$(scratch)
  mkdir -p "$dir/architecture" "$dir/app/src/main/java/com/example/graph"
  printf 'app\tcom.example.graph\tfeature\t-\t-\n' > "$dir/architecture/structure.tsv"
  printf 'class Alpha\n' > "$dir/app/src/main/java/com/example/graph/Alpha.kt"
  printf 'class Beta {\n  fun use() = Alpha()\n}\n' > "$dir/app/src/main/java/com/example/graph/Beta.kt"
  printf 'class Gamma {\n  val n = 1\n}\n' > "$dir/app/src/main/java/com/example/graph/Gamma.kt"

  out=$(cd "$dir" && SENSORS_ID=package-cohesion SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=0.5 SENSORS_COMPARISON=greater-than \
    SENSORS_CONDITIONS='[]' SENSORS_ROW='{"id":"package-cohesion","roots":"app=app/src/main/java","minFiles":1}' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-cohesion.sh" 2>"$dir/table.txt")
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  table=$(cat "$dir/table.txt")
  assert_contains "$table" "$(printf '0.667\t3\t2\tapp\tcom.example.graph')" \
    "the share, the file count and the largest component's members are the row's three numbers"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"measurement":"0.667"' "the measurement is the share, not the member count"
  assert_contains "$findings" '"verdict":"violation"' "a share past the bound is a violation"
  assert_contains "$findings" '2 of 3' "the claim names the component and the row's size"

  # The direction is the row's: the same share under `below-floor` at 0.6 is inside the bound, at 0.9 it is the
  # condition the row exists to report — a row that is no component at all.
  out=$(cd "$dir" && SENSORS_ID=package-cohesion SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=0.6 SENSORS_COMPARISON=below-floor \
    SENSORS_CONDITIONS='[]' SENSORS_ROW='{"id":"package-cohesion","roots":"app=app/src/main/java","minFiles":1}' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-cohesion.sh" 2>/dev/null)
  assert_contains "$out" '"verdict":"clear"' "the other direction reads the same share as inside the bound: $out"
  out=$(cd "$dir" && SENSORS_ID=package-cohesion SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=0.9 SENSORS_COMPARISON=below-floor \
    SENSORS_CONDITIONS='[]' SENSORS_ROW='{"id":"package-cohesion","roots":"app=app/src/main/java","minFiles":1}' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-cohesion.sh" 2>/dev/null)
  assert_contains "$out" '"verdict":"violation"' "and reports the row as the flat namespace the other row names: $out"
}

# A row below the floor is silent rather than healthy: a share of two files says nothing, so the row emits no
# measurement at all — and a condition it had recorded before it shrank clears as outside the scope.
# A declaration keyword is not a declared type name: `data class`, `sealed class`, `internal enum class` and
# `internal object` must name their own types, never the keyword the parser happens to read first, or every file
# carrying that keyword becomes a false edge to the last such file.
case_packageCohesion_aDeclarationKeywordIsNotATypeName() {
  local dir out status table findings
  dir=$(scratch)
  mkdir -p "$dir/architecture" "$dir/app/src/main/java/com/example/words"
  printf 'app\tcom.example.words\tfeature\t-\t-\n' > "$dir/architecture/structure.tsv"
  printf 'data class Alpha {\n  private enum class Kind { A }\n  companion object\n}\n' > "$dir/app/src/main/java/com/example/words/Alpha.kt"
  printf 'sealed class Beta\n' > "$dir/app/src/main/java/com/example/words/Beta.kt"
  printf 'internal enum class Gamma { A }\n' > "$dir/app/src/main/java/com/example/words/Gamma.kt"
  printf 'internal object Delta\n' > "$dir/app/src/main/java/com/example/words/Delta.kt"

  out=$(cd "$dir" && SENSORS_ID=package-cohesion SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=0.5 SENSORS_COMPARISON=greater-than \
    SENSORS_CONDITIONS='[]' SENSORS_ROW='{"id":"package-cohesion","roots":"app=app/src/main/java","minFiles":1}' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-cohesion.sh" 2>"$dir/table.txt")
  status=$?
  assert_eq "0" "$status" "the measurement runs: $out"
  table=$(cat "$dir/table.txt")
  assert_contains "$table" "$(printf '0.250\t4\t1\tapp\tcom.example.words')" \
    "a declaration keyword is not a type name, so no two files are connected: $table"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_not_contains "$findings" '"verdict":"violation"' "four unrelated files are not one component"
  assert_contains "$findings" '"verdict":"clear"' "the row is clear once the keywords are not names"
}

case_packageCohesion_aRowBelowTheFileFloorReportsNothing() {
  local dir out table findings
  dir=$(scratch)
  mkdir -p "$dir/architecture" "$dir/app/src/main/java/com/example/tiny"
  printf 'app\tcom.example.tiny\tfeature\t-\t-\n' > "$dir/architecture/structure.tsv"
  printf 'class Alpha\n' > "$dir/app/src/main/java/com/example/tiny/Alpha.kt"
  printf 'class Beta {\n  fun use() = Alpha()\n}\n' > "$dir/app/src/main/java/com/example/tiny/Beta.kt"

  out=$(cd "$dir" && SENSORS_ID=package-cohesion SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=0.5 SENSORS_COMPARISON=greater-than \
    SENSORS_CONDITIONS='[]' SENSORS_ROW='{"id":"package-cohesion","roots":"app=app/src/main/java","minFiles":3}' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-cohesion.sh" 2>"$dir/table.txt")
  table=$(cat "$dir/table.txt")
  assert_empty "$table" "a row below the file floor is not measured ($table)"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_not_contains "$findings" '"package":"com.example.tiny"' "a row below the floor emits no condition"
  assert_not_contains "$findings" '"measurement":"1.000"' "and no share of its own"
  # The row still reaches a verdict: it prints the row-level clear, which the runner reads as a green run.
  assert_contains "$findings" '"verdict":"clear"' "the row that measured nothing still reports"
  assert_contains "$findings" '"module":"none"' "and its verdict is the row's own, not a package's"

  # A condition recorded before the row shrank clears under its own identity, as outside the row's scope.
  out=$(cd "$dir" && SENSORS_ID=package-cohesion SENSORS_ROOT="$dir" \
    SENSORS_INPUT="$dir/architecture/structure.tsv" SENSORS_THRESHOLD=0.5 SENSORS_COMPARISON=greater-than \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"module":"app","package":"com.example.tiny"}}]' \
    SENSORS_ROW='{"id":"package-cohesion","roots":"app=app/src/main/java","minFiles":3}' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/package-cohesion.sh" 2>/dev/null)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"package":"com.example.tiny"' "the recorded condition is answered under its own row"
  assert_contains "$findings" '"verdict":"clear"' "a row that shrank below the floor clears its condition"
  assert_contains "$findings" '"measurement":"outside-scope"' "and says no share was measured, rather than naming one"
}

# A case red in one gate run and green in the next is a flake only when both verdicts were taken on **one** tree
# under test (issue #1365). The row's identity is the case — never the flip — so a case that flips twice arrives
# as one condition whose claim names both commits, and the same case red on two different trees is two deltas
# rather than one flake. The absence of a gate log is the row's own clear, so a red run never arrives as "nothing
# flips" (a row that prints nothing is read as a failed check).
case_flake_aCaseThatFlipsOnOneTreeIsReported() {
  local dir empty out findings row
  dir=$(scratch)
  mkdir -p "$dir/.pi/issue-loop/items/101" "$dir/.pi/issue-loop/items/102" "$dir/.pi/issue-loop/items/103"

  # One tree under test, measured twice: `suite#aCase` red in the first run and green in the second. The same
  # tree's `suite#anotherCase` is green both times, and `suite#thirdCase` is red on one tree and green on another
  # — two commits, never a flake.
  printf 'LOOP-GATE-TREE: head=aaaabbbbccccddddeeeeffff0000111122223333 diff=7edcba98\nFAIL suite#aCase\nPASS suite#anotherCase\n' \
    > "$dir/.pi/issue-loop/items/101/gate.log"
  printf 'LOOP-GATE-TREE: head=aaaabbbbccccddddeeeeffff0000111122223333 diff=7edcba98\nPASS suite#aCase\nPASS suite#anotherCase\nFAIL suite#thirdCase\n' \
    > "$dir/.pi/issue-loop/items/102/gate.log"
  printf 'LOOP-GATE-TREE: head=9999888877776666555544443333222211110000 diff=01234567\nPASS suite#thirdCase\n' \
    > "$dir/.pi/issue-loop/items/103/gate.log"

  out=$(cd "$dir" && SENSORS_ID=flake-rate SENSORS_ROOT="$dir" SENSORS_THRESHOLD=0 \
    SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/flake-rate.sh" 2>&1)
  assert_eq "0" "$?" "the measurement runs: $out"
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"case":"suite#aCase"' "the case red then green on one tree is the condition"
  assert_contains "$findings" '"verdict":"violation"' "a case reporting two verdicts on one tree is a violation"
  assert_eq "1" "$(printf '%s\n' "$findings" | grep -c '"case":"suite#aCase"' || true)" \
    "the row files the case once, never one item per flip"
  assert_contains "$findings" 'commit aaaabbb' "the claim names the commit the two verdicts were taken on"
  assert_contains "$findings" 'red 1x green 1x' "and both verdicts"
  assert_contains "$findings" '101/gate.log, 102/gate.log' "and the runs that disagree"
  assert_not_contains "$findings" 'suite#anotherCase' "a case green in both runs is no condition"
  assert_not_contains "$findings" 'suite#thirdCase' "red on one tree and green on another is never a flake"

  # The bound is the row's, not the script's: retuning the check is one edit in the registry.
  row=$(jq -c '.rows[] | select(.id == "flake-rate")' "$SENSORS_ENGINE/sensors.json")
  assert_eq "tools/sensors/metrics/flake-rate.sh" "$(jq -r '.cmd' <<< "$row")" "the row runs this measurement"
  assert_eq "0" "$(jq -r '.threshold' <<< "$row")" "the row fires above zero flips per case"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "and fires above it"
  assert_eq "1" "$(jq -r '.consecutive' <<< "$row")" "one run is enough to file a flip"
  assert_eq "3" "$(jq -r '.maxFilings' <<< "$row")" "a bad week is bounded by the row's own ceiling"
  assert_eq "bug" "$(jq -r '.class' <<< "$row")" "a case that cannot decide a verdict is filed as a bug"
  assert_eq '["case"]' "$(jq -c '.fingerprint.fields' <<< "$row")" "the condition's identity is the case"
  assert_empty "$(grep -nE 'threshold=[0-9]|threshold="?[0-9]' "$SENSORS_ENGINE/metrics/flake-rate.sh" || true)" \
    "the script holds no threshold constant"
  assert_contains "$(cat "$SENSORS_ENGINE/metrics/flake-rate.sh")" 'SENSORS_THRESHOLD' \
    "the bound comes from the row"

  # A condition recorded before the case stopped flipping clears under its own identity, so the issue closes
  # rather than staying open on a case the record no longer reports.
  out=$(cd "$dir" && SENSORS_ID=flake-rate SENSORS_ROOT="$dir" SENSORS_THRESHOLD=0 \
    SENSORS_CONDITIONS='[{"state":"OPEN","condition":{"kind":"flake-rate","case":"suite#settledCase"}}]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/flake-rate.sh" 2>/dev/null)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"case":"suite#settledCase"' "the recorded condition is answered under its own identity"
  assert_contains "$findings" '"verdict":"clear"' "and clears"

  # An archive with no gate log at all still reaches a verdict: the row names the absence rather than printing
  # nothing, which the runner would read as a failed check.
  empty=$(scratch)
  out=$(cd "$empty" && SENSORS_ID=flake-rate SENSORS_ROOT="$empty" SENSORS_THRESHOLD=0 \
    SENSORS_CONDITIONS='[]' SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/flake-rate.sh" 2>/dev/null)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"clear"' "an archive with no gate log is a clear, not a failed check"
  assert_contains "$findings" '"case":"stream-absent"' "and the absence is named as its own token"
}

# --------------------------------------------------------------------------- the inventory
#
# The fixture report is one `grype` scan of the SBOM the build publishes: seven advisories over six components
# of the seven severity/remedy combinations the two levels are drawn on. Every case measures against it, so the
# rows' contract is asserted on those numbers rather than on invented ones.
vulnerability_findings() { printf '%s\n' "$(fixture sensors/grype-findings.json)"; }

# One inventory row's findings, run the way `run.sh` runs it: the row's own id (the level is the row's
# declaration, read from the registry) and the fixture report as the input.
vulnerability_row() { # <row-id> <threshold> [<input>]
  local id="$1" threshold="$2" input="${3:-$(vulnerability_findings)}"
  ( cd "$SENSORS_REPO_ROOT" && SENSORS_ID="$id" SENSORS_ROOT="$SENSORS_REPO_ROOT" \
    SENSORS_THRESHOLD="$threshold" SENSORS_INPUT="$input" SENSORS_CONDITIONS='[]' \
    SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
    bash "$SENSORS_ENGINE/metrics/vulnerability.sh" 2>&1 )
}

# The immediate level is what an upgrade can take away now: an advisory the scanner names a remedy for, and
# every advisory at Critical or High whatever its remedy. It is a bug per advisory and component, so the
# identity is that pair and one component's four advisories are four items.
case_sensors_theAdvisoryWithARemedyIsABug() {
  local out findings
  out=$(vulnerability_row vulnerability-immediate 0)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)

  assert_eq "3" "$(printf '%s\n' "$findings" | grep -c '"verdict":"violation"')" \
    "three advisories are reachable now, not seven: $out"
  assert_contains "$findings" '"advisory":"CVE-2026-1111"' "a High advisory with a remedy is an immediate condition"
  assert_contains "$findings" '"package":"org.example:http-client"' "and it names the component to upgrade"
  # A Critical advisory with no remedy is still immediate: the level is what a reader must act on, not only what
  # an upgrade removes (a later fix must not be the reason a Critical advisory goes unreported).
  assert_contains "$findings" '"advisory":"CVE-2026-2222"' "a Critical advisory is immediate even with no remedy"
  assert_contains "$findings" '"advisory":"CVE-2026-3333"' "a Medium advisory with a remedy is immediate"
  assert_contains "$findings" "$(fingerprint_of advisory CVE-2026-1111 package org.example:http-client)" \
    "the condition's identity is the advisory and the component"
  # The claim names the version and the version that fixes it, so the item says what to change to.
  assert_contains "$findings" '2.14.0' "the claim names the version that is in the build"
  assert_contains "$findings" '2.15.0' "and the version that fixes it"
  # The tracked level's advisories are not this row's: an unfixed Medium and a Low are below it.
  assert_not_contains "$findings" 'CVE-2026-4444' "an unfixed Medium advisory is not an immediate condition"
  assert_not_contains "$findings" 'CVE-2026-5555' "a Low advisory is not an immediate condition"
  assert_not_contains "$findings" 'CVE-2026-7777' "a Negligible advisory is below every floor: $out"
}

# The tracked level is the remainder at or above Low, and it is per component rather than per advisory: the
# advisories are named in the claim and the item is the component, so a component that collects advisories does
# not turn one upgrade into five items.
case_sensors_theTrackedLevelIsOneItemPerPackage() {
  local out findings
  out=$(vulnerability_row vulnerability-todo 0)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)

  assert_eq "2" "$(printf '%s\n' "$findings" | grep -c '"verdict":"violation"')" \
    "two components hold the advisories below the immediate level: $out"
  assert_contains "$findings" '"package":"libbar"' "the component is the condition, not its two advisories"
  assert_contains "$findings" '"measurement":"2"' "and its measurement is how many advisories it holds"
  assert_contains "$findings" "$(fingerprint_of package libbar)" "the identity is the component"
  assert_contains "$findings" 'CVE-2026-4444' "the claim names the unfixed Medium advisory"
  assert_contains "$findings" 'CVE-2026-5555' "and the Low one beside it"
  assert_contains "$findings" '"package":"org.example:util"' "a Low advisory with a remedy is tracked too"
  assert_contains "$findings" '"measurement":"1"' "and measures the one it holds"
  # The immediate level is not repeated here, and a Negligible advisory is below both floors.
  assert_not_contains "$findings" 'CVE-2026-1111' "an immediate advisory is not a tracked condition"
  assert_not_contains "$findings" 'CVE-2026-2222' "nor is a Critical one"
  assert_not_contains "$findings" 'CVE-2026-7777' "a Negligible advisory is below every floor: $out"
}

# No report is the third outcome, never a clear: a scan that has not run yet has not measured the inventory, and
# a row that answered `clear` would close every item it had filed.
case_sensors_anAbsentVulnerabilityReportIsAThirdOutcome() {
  local dir out findings
  dir=$(scratch)
  out=$(vulnerability_row vulnerability-immediate 0 "$dir/no-such-report.json")
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"error"' "a missing report is the third outcome: $out"
  assert_contains "$findings" 'no-vulnerability-report' "and the reason is named"
  assert_not_contains "$findings" '"verdict":"clear"' "an absent report never clears a condition"

  # A report that is there and unreadable is a failed measurement of its own, named apart.
  printf '%s\n' 'not json' > "$dir/broken.json"
  out=$(vulnerability_row vulnerability-immediate 0 "$dir/broken.json")
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" 'unreadable-vulnerability-report' "an unreadable report is its own reason"
}

# The scanner's currency is one committed pin, measured as the days since the release it names: the inventory is
# only as good as the advisory database the scanner came with, and a pin nobody looks at is the same silence as
# an inventory nobody reads.
case_sensors_aPinPastItsBoundIsACondition() {
  local out findings row broken
  # The row as the registry declares it: the pin is the row's own object, so the case varies the instant alone and
  # the reading the registry ships with is what a run measures.
  row=$(jq -c '.rows[] | select(.id == "grype-currency")' "$SENSORS_ENGINE/sensors.json")
  [ -n "$row" ] || fail "the registry declares no grype-currency row"

  currency_row() { # <row-json> <now>
    ( cd "$SENSORS_REPO_ROOT" && SENSORS_ID=grype-currency SENSORS_ROW="$1" SENSORS_ROOT="$SENSORS_REPO_ROOT" \
      SENSORS_THRESHOLD=30 SENSORS_NOW="$2" SENSORS_CONDITIONS='[]' \
      SENSORS_PROFILE="$SENSORS_REPO_ROOT/tools/tooling.json" \
      bash "$SENSORS_ENGINE/metrics/grype-currency.sh" 2>&1 )
  }

  # Thirty days on the day is inside the bound; one day past it is the condition, and the number is the days.
  out=$(currency_row "$row" 2026-12-18T00:00:00Z)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"clear"' "a pin inside its bound is a clear: $out"
  assert_contains "$findings" '"measurement":"30"' "and it measures the days since the pin's release"

  out=$(currency_row "$row" 2026-12-19T00:00:00Z)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"violation"' "a pin past its bound is a condition: $out"
  assert_contains "$findings" '"measurement":"31"' "measured in days"
  assert_contains "$findings" "$(fingerprint_of scanner grype)" "the identity is the scanner the pin names"
  assert_contains "$findings" '0.122.1' "the claim names the pinned version"

  # A row whose pin cannot be read is not a currency: it is the third outcome, named.
  broken=$(jq -c '.pin |= del(.released)' <<< "$row")
  out=$(currency_row "$broken" 2026-12-19T00:00:00Z)
  findings=$(printf '%s\n' "$out" | grep '^{' || true)
  assert_contains "$findings" '"verdict":"error"' "a pin with no release day is the third outcome: $out"
  assert_contains "$findings" 'row-pin-incomplete' "and the reason is named"
}

# Every row the registry declares is a row some tick runs: a declared row that no `--rows` list names is a check
# nobody measures, and the silence reads exactly like a green one.
case_Registry_everyDeclaredRowIsNamedByARowsList() {
  local file declared selected id
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"
  declared=$(jq -r '.rows[].id' "$SENSORS_ENGINE/sensors.json" | sort -u)
  selected=$(grep -o -- '--rows [a-z0-9,.-]*' "$file" | sed 's/^--rows //' | tr ',' '\n' | sort -u)
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    grep -qx -- "$id" <<< "$selected" ||
      fail "the registry declares '$id' and no --rows list in .github/workflows/sensors.yml runs it"
  done <<< "$declared"
  while IFS= read -r id; do
    [ -n "$id" ] || continue
    grep -qx -- "$id" <<< "$declared" ||
      fail "the workflow selects '$id', which the registry does not declare"
  done <<< "$selected"
}

# The inventory is scanned into the report the rows read, and that happens before the rows run: a step after
# them measures the previous tick's inventory, and a step with no gate measures a commit whose SBOM has not
# been published.
case_workflow_theInventoryIsScannedBeforeItsRowsRun() {
  local file scan_block rows_block fetch_block scan_line rows_line
  file="$SENSORS_REPO_ROOT/.github/workflows/sensors.yml"
  [ -f "$file" ] || fail "the sensor pipeline has no file"

  fetch_block=$(awk "/- name: Fetch this commit.s build record/ { inside = 1; next }
                     inside && /^[[:space:]]*- name:/ { inside = 0 } inside" "$file")
  assert_contains "$fetch_block" 'sbom-ready=true' "the SBOM's readiness is reported"
  assert_contains "$fetch_block" 'naviveylin-sbom' "from the artifact the build publishes"

  scan_block=$(awk '/- name: Scan the inventory/ { inside = 1; next }
                    inside && /^[[:space:]]*- name:/ { inside = 0 } inside' "$file")
  [ -n "$scan_block" ] || fail "no step scans the inventory"
  assert_contains "$scan_block" 'grype-findings.json' "the scan writes the record its rows read"
  assert_contains "$scan_block" 'tools/sensors/sensors.json' "the scanner's version is the pin the registry carries"
  assert_contains "$scan_block" 'sbom-ready' "the scan runs only for a commit whose SBOM is published"

  rows_block=$(awk '/- name: Run the inventory rows/ { inside = 1; next }
                     inside && /^[[:space:]]*- name:/ { inside = 0 } inside' "$file")
  [ -n "$rows_block" ] || fail "no step runs the inventory rows"
  assert_contains "$rows_block" 'vulnerability-immediate,vulnerability-todo' \
    "both levels are selected in the one step"
  assert_contains "$rows_block" 'sbom-ready' "and that step waits for the same record the scan read"

  scan_line=$(grep -n 'name: Scan the inventory' "$file" | cut -d: -f1)
  rows_line=$(grep -n 'name: Run the inventory rows' "$file" | cut -d: -f1)
  [ "$scan_line" -lt "$rows_line" ] || fail "the scan runs after the rows that read its report"
}

