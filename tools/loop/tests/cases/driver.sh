#!/usr/bin/env bash
# The cases of group `driver`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'driver#aGroupFilterRunsOnlyItsOwnCases'
  printf '%s\n' 'driver#aFilterThatNamesNoCaseRefuses'
  printf '%s\n' 'driver#theSuiteDoesNotInheritTheRunsRoots'
  printf '%s\n' 'driver#theListIsFilteredTheSameWayASuiteRunIs'
  printf '%s\n' 'driver#aShardRunsItsShareAndCoversTheSetWithItsSiblings'
  printf '%s\n' 'driver#theSuitePaysOneSecondOfForgeWaitUnlessTheCallerNamesAnother'
  printf '%s\n' 'driver#theSummaryNamesWhatEachGroupCost'
  printf '%s\n' 'driver#theTimesFigureIsAskedForNotAssumed'
  printf '%s\n' 'driver#aCaseThatAsksForNoCoreCompilesNothing'
  printf '%s\n' 'driver#aCaseThatAsksForTheCoreGetsItOrRefuses'
  printf '%s\n' 'driver#theCoreIsCompiledOncePerSuite'
  printf '%s\n' 'driver#aFileFilterRunsOnlyTheCasesTheDeltaOwns'
  printf '%s\n' 'driver#aFileSetThatNamesNoCaseIsRefused'
  printf '%s\n' 'driver#anEmptyDeltaIsStatedWhenTheCallerAllowsIt'
  printf '%s\n' 'driver#aCoreFileOwesEveryCase'
  printf '%s\n' 'driver#aHunkInACaseBodySelectsThatCaseOnly'
  printf '%s\n' 'driver#aHunkOutsideEveryCaseBodyOwesEveryCase'
  printf '%s\n' 'driver#aHunkInEachOfTwoCasesFilesSelectsBothCases'
  printf '%s\n' 'driver#everyCaseDeclaresTheFilesItCanReach'
  printf '%s\n' 'driver#aCasesScratchRootIsTheSameWidthWhateverTheSlot'
  printf '%s\n' 'driver#aCaseWithNoSelectionRowIsRefused'
  printf '%s\n' 'driver#anArmTableInASecondFileIsCompared'
  printf '%s\n' 'driver#everyEngineScriptIsInTheTable'
  printf '%s\n' 'driver#noEngineFileExceedsItsBound'
  printf '%s\n' 'driver#theLayoutTableIsRaisedByItsTool'
  printf '%s\n' 'driver#everyEmittedFieldIsDeclared'
  printf '%s\n' 'driver#aFileWithoutABoundIsRefused'
  printf '%s\n' 'driver#aNameAssignedTwiceIsRefused'
  printf '%s\n' 'driver#anUndeclaredReadIsRefused'
  printf '%s\n' 'driver#aLocalIsNotAShareOfAnotherFilesName'
  printf '%s\n' 'driver#aQuotedProgramIsNotAShellRead'
  printf '%s\n' 'driver#aCallInPipelinePositionIsARead'
  printf '%s\n' 'driver#theSharedNamesAreDeclared'
  printf '%s\n' 'driver#theReaderOrderIsNotPartOfTheComparison'
  printf '%s\n' 'driver#theSourceOrderIsDeclared'
  printf '%s\n' 'driver#aCallToALaterFilesFunctionFails'
  printf '%s\n' 'driver#everyEngineFileHasOneOwner'
  printf '%s\n' 'driver#anOwnedFunctionIsInItsOwnersFile'
  printf '%s\n' 'driver#aKindIsEmittedOnlyByItsOwner'
  printf '%s\n' 'driver#everyPrintOnlySiteIsConverted'
  printf '%s\n' 'driver#aDeclarationNamingAnUnknownFileFails'
  printf '%s\n' 'driver#theSelectionFollowsTheOwner'
  printf '%s\n' 'driver#theMovedEngineBehavesAsItDid'
  printf '%s\n' 'driver#theSuiteRunsItsCasesInAPool'
  printf '%s\n' 'driver#theCaseBoundScalesWithThePool'
  printf '%s\n' 'driver#aCaseThatBlocksIsEndedByItsOwnBound'
  printf '%s\n' 'driver#aCaseInsideItsBoundKeepsItsOwnVerdict'
  printf '%s\n' 'driver#aSuiteEndsInsideTheCeilingItsCallerNamed'
  printf '%s\n' 'driver#aCeilingTheSuiteFitsInsideChangesNothing'
  printf '%s\n' 'driver#aRunningCasePrintsItsOwnLines'
  printf '%s\n' 'driver#aCaseThatLeavesAProcessBehindIsSweptWithIt'
  printf '%s\n' 'driver#aSecondSuiteInOneRepositoryIsRefused'
  printf '%s\n' 'driver#noFixtureFifoIsOpenedWriteOnly'
  printf '%s\n' 'driver#noEventCarriesACoordinate'
  printf '%s\n' 'driver#aSecondCasesFileIsVisibleToBothStartUpReaders'
  printf '%s\n' 'driver#theCasesMoveWithoutARead'
  printf '%s\n' 'driver#aFixturesTextIsNotACaseBody'
  printf '%s\n' 'driver#theMovedGroupsLiveInTheirOwnFiles'
  printf '%s\n' 'driver#theCaseIndexIsItsOwnFile'
  printf '%s\n' 'driver#theSetIsPricedBeforeItRuns'
  printf '%s\n' 'driver#aCaseWhoseInputsMovedIsUnpriced'
  printf '%s\n' 'driver#theProjectionIsThePoolNotTheSum'
  printf '%s\n' 'driver#aSetOverItsBoundRunsNothing'
  printf '%s\n' 'driver#aCeilingThatCoversTheSetIsRecorded'
  printf '%s\n' 'driver#theRefusalNamesThePoolItAssumed'
  printf '%s\n' 'driver#aScratchRootACaseMadeReadOnlyIsStillRemoved'
  printf '%s\n' 'driver#theDeliveryArmIsItsOwnersBody'
  printf '%s\n' 'driver#theEvidenceReadingIsItsOwnersBody'
  printf '%s\n' 'driver#theGateFieldIsItsOwnersBody'
  printf '%s\n' 'driver#theRedTallyRefusalIsTheGateArmsBody'
  printf '%s\n' 'driver#theReviewRoundsChildIsItsOwnersBody'
  printf '%s\n' 'driver#theReviewPhaseHasARowAndASite'
  printf '%s\n' 'driver#theReviewWriteGuardsAreTheArmsBody'
  printf '%s\n' 'driver#theReviewBoundArmsAndTheGreenCutAreTheArmsBody'
  printf '%s\n' 'driver#theReviewVerdictIsTheArmsBody'
  printf '%s\n' 'driver#theRoundsARefusalEarnsAreTheArmsBody'
  printf '%s\n' 'driver#theCloseMergeIsTheArmsBody'
  printf '%s\n' 'driver#theClosureIsTheArmsBody'
  printf '%s\n' 'driver#theRunsReportIsTheArmsBody'
  printf '%s\n' 'driver#theBoundaryCaseDeclaresTheFilesItGuards'
}

case_driver_aCaseThatAsksForNoCoreCompilesNothing() {
  # files: tools/loop/tests/loop-selftest.sh
  local d bin log out status
  d=$(scratch); bin="$d/bin"; log="$d/javac.log"
  mkdir -p "$bin"
  cat > "$bin/javac" <<SHIM
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$log"
echo "javac: this probe does not compile anything" >&2
exit 1
SHIM
  chmod +x "$bin/javac"
  out=$(PATH="$bin:$PATH" bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case 'state#initAndShowRoundTrips' 2>&1); status=$?
  assert_eq "0" "$status" "a case that asks for no core runs without one: $out"
  assert_contains "$out" "PASS state#initAndShowRoundTrips" "and the case is the one that passed: $out"
  assert_eq "" "$(cat "$log" 2>/dev/null)" "the driver compiled nothing for it (javac was invoked: $(cat "$log" 2>/dev/null))"
  return 0
}
case_driver_aCaseThatAsksForTheCoreGetsItOrRefuses() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf bin out status
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#asksForTheCore')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  declare -F core_ensure >/dev/null || {
    echo "the driver hands a case no way to ask for the core" >&2
    exit 1
  }
  core_ensure
  [ -f "${ISSUES_CORE_CLASSES:-/nonexistent}/Cases.class" ] || {
    echo "the driver handed the case no compiled class path: '${ISSUES_CORE_CLASSES:-}'" >&2
    exit 1
  }
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"

  # The suite this case runs inside may have compiled a core of its own (`ISSUES_CORE_CLASSES`); the nested
  # driver is asked to compile its own, so what it hands the case is the nested driver's work.
  out=$( ( unset ISSUES_CORE_CLASSES; bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#asksForTheCore' ) 2>&1); status=$?
  assert_eq "0" "$status" "a case that asks for the core is handed the compiled class path: $out"
  assert_contains "$out" "PASS stub#asksForTheCore" "and the case is the one that passed: $out"

  # A scratch root of its own, so the classes the first half compiled are not what this half runs on. The broken
  # configuration is a *second* file: writing it into `$conf` would truncate the file `sed` is reading, and the
  # nested driver would then be handed an empty one (its isolation held by `lib.sh`'s fallback, not by this case).
  broken_conf="$d/loop-broken.conf"
  bin="$d/bin"; mkdir -p "$bin" "$tmp/broken"
  cat > "$bin/javac" <<'SHIM'
#!/usr/bin/env bash
echo "javac: this probe does not compile anything" >&2
exit 1
SHIM
  chmod +x "$bin/javac"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp/broken\"|" "$conf" > "$broken_conf" || fail "could not write the loop configuration"
  out=$( ( unset ISSUES_CORE_CLASSES; LOOP_CONF="$broken_conf" PATH="$bin:$PATH" bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#asksForTheCore' ) 2>&1); status=$?
  assert_eq "1" "$status" "a case that asks for a core that cannot compile fails the suite: $out"
  assert_contains "$out" "the issue tooling's Java core does not compile" "and the refusal names the cause: $out"
  return 0
}
case_driver_theCoreIsCompiledOncePerSuite() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp bin log out status conf invocations
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"; bin="$d/bin"; log="$d/javac.log"
  mkdir -p "$tmp" "$bin"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#asksFirst' 'stub#asksSecond')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  declare -F core_ensure >/dev/null || {
    echo "the driver hands a case no way to ask for the core" >&2
    exit 1
  }
  core_ensure
  [ -f "${ISSUES_CORE_CLASSES:-/nonexistent}/Cases.class" ] || {
    echo "the driver handed the case $1 no compiled class path: '${ISSUES_CORE_CLASSES:-}'" >&2
    exit 1
  }
}
CASES
  cat > "$bin/javac" <<SHIM
#!/usr/bin/env bash
printf '%s\n' "\$*" >> "$log"
dir=""
while [ \$# -gt 0 ]; do
  if [ "\$1" = "-d" ]; then dir="\$2"; shift; fi
  shift
done
[ -n "\$dir" ] || { echo "javac: this probe needs a -d directory" >&2; exit 1; }
mkdir -p "\$dir" && : > "\$dir/Cases.class"
SHIM
  chmod +x "$bin/javac"
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"

  # Both stub cases are selected — the driver runs its whole two-case suite, which is the shape the invariant is
  # about. `ISSUES_CORE_CLASSES` is unset so what they are handed is the nested driver's own compile, and the
  # count is read from the probe's log rather than from anything the driver prints about itself.
  out=$( ( unset ISSUES_CORE_CLASSES; LOOP_CONF="$conf" PATH="$bin:$PATH" bash "$nested/tools/loop/tests/loop-selftest.sh" ) 2>&1); status=$?
  assert_eq "0" "$status" "a suite whose selection is two asking cases runs: $out"
  assert_contains "$out" "PASS stub#asksFirst" "and the first asking case ran, handed the compiled class path: $out"
  assert_contains "$out" "PASS stub#asksSecond" "and so did the second: $out"
  assert_contains "$out" "loop-selftest: all 2 cases passed" "and the suite reported both of them: $out"
  invocations=$(wc -l < "$log" 2>/dev/null | tr -d ' ')
  assert_eq "1" "${invocations:-0}" "the core is compiled once for the suite, not once per asking case (javac ran ${invocations:-0} times, recorded in $log)"
  return 0
}
case_driver_aGroupFilterRunsOnlyItsOwnCases() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc
  d=$(scratch); driver_selection_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --group alpha 2>&1); rc=$?
  assert_eq "0" "$rc" "the group's two cases pass: $out"
  assert_contains "$out" "s, selection: --group alpha" \
    "and the summary names the selection it ran beside what it cost, so a green filtered run never reads like the whole suite: $out"
  # The pool runs the group's cases at once, so the order they recorded themselves in is the order they finished in:
  # what the filter owes is the set (issue #260).
  assert_eq "alpha#one alpha#two " "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ')" \
    "exactly the group's cases ran, and no case of the other group: $(cat "$d/ran" 2>/dev/null)"
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'alpha#*' 2>&1); rc=$?
  assert_eq "0" "$rc" "the same selection by pattern passes: $out"
  assert_eq "alpha#one alpha#two " "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ')" \
    "the pattern selected the same two cases: $(cat "$d/ran" 2>/dev/null)"
  # Both filters at once are an intersection, not a union: a caller narrowing a group with a pattern gets the
  # cases that pass both, which is what makes `--group run --case 'run#*Cap*'` mean what it reads as.
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --group alpha --case 'alpha#one' 2>&1); rc=$?
  assert_eq "0" "$rc" "a group narrowed by a pattern passes: $out"
  assert_eq "alpha#one" "$(cat "$d/ran" 2>/dev/null)" \
    "the intersection is one case, not the group: $(cat "$d/ran" 2>/dev/null)"
  return 0
}
case_driver_aFilterThatNamesNoCaseRefuses() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc
  d=$(scratch); driver_selection_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --group nope 2>&1); rc=$?
  assert_eq "2" "$rc" "an unknown group is a usage refusal: $out"
  assert_contains "$out" "no case carries the group: nope" "and it names the group it could not find: $out"
  [ ! -e "$d/ran" ] || fail "a refused group still ran cases: $(cat "$d/ran")"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'nope#*' 2>&1); rc=$?
  assert_eq "2" "$rc" "a pattern that names no case is a usage refusal: $out"
  assert_contains "$out" "no such case: nope#*" "and it names the pattern: $out"
  [ ! -e "$d/ran" ] || fail "a refused pattern still ran cases: $(cat "$d/ran")"
  return 0
}
case_driver_theSuiteDoesNotInheritTheRunsRoots() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-trim-result.mjs tools/loop/run.sh
  # A root the run exported is not one a case declared: `readRoots` (`tools/pi-trim-result.mjs`) spells a path under
  # `LOOP_WORKTREE` relative to it, so a case that types an absolute path is answered with a spelling it never wrote.
  # The measurement this holds: started from inside the loop's own worktree, four cases went red on a green tree and
  # green again from a shell that exported nothing (issue #1009, caught by item #1018's gate). The nested run below is
  # the shape that fails — `LOOP_WORKTREE` set to the root the case's temp dir sits under — so this case is red where
  # the driver forwards it and green where the driver drops it.
  #
  # The run's own state file is a root of the same kind (issue #1066): `tools/loop/run.sh:85` exports
  # `LOOP_STATE_FILE`, and the record it names stands under this tree while a case's scratch project does too, so the
  # engine's tree check keeps the path instead of refusing it. The run of 2026-11-24 wrote the suite's fixture items
  # `#22` and `#32` into the live `run.json` that way, and the chain charged #984's attempt to `#22`. The fourth name
  # in the guard below is red where the driver forwards that root and green where it drops it.
  local out
  for v in LOOP_WORKTREE LOOP_TOOL_RESULT_LEDGER LOOP_WORKTREE_SCRATCH_PATHS LOOP_STATE_FILE; do
    [ -z "${!v:-}" ] || fail "the driver handed the run's own root to the suite: $v=${!v}"
  done
  out=$(LOOP_WORKTREE="$LOOP_PROJECT_ROOT" bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" \
    --case 'repeat#aRepeatReadIsNamedNotHandedOverAgain' 2>&1)
  assert_contains "$out" 'PASS repeat#aRepeatReadIsNamedNotHandedOverAgain' \
    "a case run under a root the run exported still names the path it typed: $(printf '%s' "$out" | head -3)"
  assert_not_contains "$out" 'not found in' "and the notice it read was not a relative spelling"
  # The state root is held the same way, with the suite this case starts rather than the case itself: a suite started
  # under a state path it never declared must not hand that path to the case it runs (issue #1066). The marker keeps
  # the arm from nesting a third time.
  if [ -z "${LOOP_SELFTEST_NESTED_ARM:-}" ]; then
    out=$(LOOP_SELFTEST_NESTED_ARM=1 LOOP_STATE_FILE="$(scratch)/run.json" \
      bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" \
      --case 'driver#theSuiteDoesNotInheritTheRunsRoots' 2>&1)
    assert_contains "$out" 'PASS driver#theSuiteDoesNotInheritTheRunsRoots' \
      "a suite started under the run's state path hands no case that path: $(printf '%s' "$out" | head -3)"
  fi
  return 0
}
case_driver_aShardRunsItsShareAndCoversTheSetWithItsSiblings() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  # A selection wider than one runner is cut into shares, and the cut owes two properties: every case of the selection
  # lands in exactly one share, and a share is balanced without a cost table — a fresh CI checkout has none, and the
  # table a local run keeps is written after the cases it prices (issue #1438: the `run` group alone was 5 732 s of the
  # set's 12 449 s, and on a 4-vCPU runner the host-derived pool is 2, so the leg ended at its 90-minute bound having
  # done 202 of its 222 cases). Round-robin over the declared order gives both: share 1 of 2 is the odd positions.
  local d nested out rc shard united
  d=$(scratch); driver_cost_probe "$d"; nested="$d/nested"
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --shard 1/2 2>&1); rc=$?
  assert_eq "0" "$rc" "the first share passes: $out"
  assert_eq "alpha#one beta#three" "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ' | sed 's/ $//')" \
    "and it ran the odd positions of the declared order: $(sort "$d/ran" 2>/dev/null | tr '\n' ' ')"
  assert_contains "$out" "selection: --shard 1/2" \
    "the summary names the share it ran, so a leg never reads like the whole suite: $out"
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --shard 2/2 2>&1); rc=$?
  assert_eq "0" "$rc" "the second share passes: $out"
  assert_eq "alpha#two" "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ' | sed 's/ $//')" \
    "and holds the even position: $(sort "$d/ran" 2>/dev/null | tr '\n' ' ')"
  # The property that lets a green pipeline of shares stand for a green suite: the shares together are the declared
  # set, each case once — a lost case and a doubled one are the same red, and both are read here rather than trusted.
  united=""
  for shard in 1/2 2/2; do
    united="$united$(bash "$nested/tools/loop/tests/loop-selftest.sh" --list --shard "$shard" 2>/dev/null)"$'\n'
  done
  assert_eq "$(printf 'alpha#one\nalpha#two\nbeta#three')" "$(printf '%s\n' "$united" | sed '/^$/d' | sort)" \
    "the two shares are the declared set, each case in exactly one: $(printf '%s ' $united)"
  # A listing answers the same question a run does, so a worker can size a leg before paying for it.
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --list --shard 2/2 2>/dev/null)
  assert_eq "alpha#two" "$out" "the list of a share is that share's cases and nothing else: $out"
  # A share outside 1..n, or a shape that names none, is refused before a case runs: `0/3` and `4/3` would otherwise
  # run nothing and report the exit status that means "everything I ran passed".
  : > "$d/ran"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --shard 4/2 2>&1); rc=$?
  assert_eq "2" "$rc" "a share above n is a usage refusal: $out"
  assert_contains "$out" "--shard 4/2: i must be between 1 and n" "and it names the share it read: $out"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --shard 1/0 2>&1); rc=$?
  assert_eq "2" "$rc" "a cut into no share is refused too: $out"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --shard one 2>&1); rc=$?
  assert_eq "2" "$rc" "and so is a shape that is not <i>/<n>: $out"
  [ ! -s "$d/ran" ] || fail "a refused share still ran cases: $(cat "$d/ran")"
  return 0
}
case_driver_theSuitePaysOneSecondOfForgeWaitUnlessTheCallerNamesAnother() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/loop.conf tools/loop/
  # A case that lands one item and asserts something else about it must not pay the close arm's forge wait, and the
  # default cannot be spelled where it reads as one: `loop.conf` *assigns* `LOOP_PR_MERGE_WAIT_SECONDS` (900 s), so a
  # suite that set its own value after sourcing the profile exported that assignment instead — the first shape of the
  # line was `${LOOP_PR_MERGE_WAIT_SECONDS-1}` and it handed every case 900 s (measured 2026-12-17). Five cases paid it:
  # `clean#aConsumedChangeIsReported` 924.18 s → 12.48 s and `state#anItemsClassSelectsTheWorkerCommand` 926.72 s →
  # 26.51 s, 4 623 s of the set's 12 449 s. This case holds both halves: the suite's own default is one second, and a
  # caller's value still wins over it.
  local d nested out rc
  d=$(scratch); nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<CASES
LOOP_SHELL_CASES=('probe#theWaitTheCaseInherits')
loop_shell_cases() { printf '%s\n' "\${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { printf 'wait=%s\n' "\${LOOP_PR_MERGE_WAIT_SECONDS:-unset}"; return 0; }
CASES
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); rc=$?
  assert_eq "0" "$rc" "the nested suite passes: $out"
  assert_contains "$out" "wait=1" \
    "a case inherits one second of forge wait, not the profile's 900: $out"
  out=$(LOOP_PR_MERGE_WAIT_SECONDS=7 bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1)
  assert_contains "$out" "wait=7" \
    "and a caller who names a value keeps it, because the profile's assignment must not win over the environment: $out"
  out=$(LOOP_PR_MERGE_WAIT_SECONDS=0 bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1)
  assert_contains "$out" "wait=0" \
    "including the zero that means 'one ask, then the refusal is the item's block': $out"
  return 0
}
case_driver_theListIsFilteredTheSameWayASuiteRunIs() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out
  d=$(scratch); driver_selection_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --list --group alpha 2>&1)
  assert_eq "$(printf 'alpha#one\nalpha#two')" "$out" \
    "the list is the group's cases and only them: $out"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1)
  assert_eq "$(printf 'alpha#one\nalpha#two\nbeta#three')" "$out" \
    "and an unfiltered list is still the whole declared set: $out"
  [ ! -e "$d/ran" ] || fail "listing runs no case, and one ran: $(cat "$d/ran")"
  return 0
}
case_driver_theSummaryNamesWhatEachGroupCost() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc alpha beta all
  d=$(scratch); driver_cost_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); rc=$?
  assert_eq "0" "$rc" "the two-group suite passes: $out"
  assert_eq "alpha#one alpha#two beta#three " "$(sort "$d/ran" 2>/dev/null | tr '\n' ' ')" \
    "and the whole declared set ran: $(cat "$d/ran" 2>/dev/null)"
  # One line per group, each with its count: the report is per group because a case's cost is paid by the group it
  # belongs to, and a set that grew unevenly is what a reader has to be able to see.
  assert_contains "$out" "loop-selftest: alpha 2 cases " "the alpha group's line names its two cases: $out"
  assert_contains "$out" "loop-selftest: beta 1 cases " "and the beta group's line names its one: $out"
  # The figure is this run's own measurement and not a constant: the case that sleeps a second is a second of its
  # group's time, so a line that printed no figure, a zero, or one group's number for the other is red.
  alpha=$(figure_of 'loop-selftest: alpha 2 cases ' "$out")
  beta=$(figure_of 'loop-selftest: beta 1 cases ' "$out")
  [ -n "$alpha" ] || fail "the alpha group's line carries no figure: $out"
  [ -n "$beta" ] || fail "the beta group's line carries no figure: $out"
  [ "${alpha%%.*}" -ge 1 ] || fail "the alpha group's figure is not what its cases paid (a second or more): $out"
  [ "${beta%%.*}" -ge 1 ] || fail "the beta group's figure is not what its case paid (a second or more): $out"
  # …and the selection's line carries the run's own figure beside the counts and the selection it already stated.
  all=$(printf '%s\n' "$out" | sed -n 's/^loop-selftest: all 3 cases passed .*— \([0-9][0-9]*\)\.[0-9][0-9] s$/\1/p')
  [ -n "$all" ] || fail "the summary line carries no figure for the selection: $out"
  [ "$all" -ge 1 ] || fail "the selection's figure is not what this run paid (a second or more): $out"
  return 0
}
case_driver_theTimesFigureIsAskedForNotAssumed() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested out rc name
  d=$(scratch); driver_cost_probe "$d"; nested="$d/nested"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); rc=$?
  assert_eq "0" "$rc" "the suite passes without --times, which is how the harness invokes it: $out"
  assert_not_contains "$out" "PASS alpha#one (" "a passing case's line carries no figure unless one is asked for: $out"
  assert_eq "3" "$(printf '%s\n' "$out" | grep -cE '^PASS [a-z]+#[A-Za-z0-9_]+$')" \
    "every case's line is its PASS and its name and nothing else: $out"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --times 2>&1); rc=$?
  assert_eq "0" "$rc" "and the same suite passes with --times: $out"
  for name in alpha#one alpha#two beta#three; do
    printf '%s\n' "$out" | grep -qE "^PASS $name \([0-9]+\.[0-9][0-9] s\)$" \
      || fail "--times adds a figure to $name's line and changes nothing else about it: $out"
  done
  return 0
}
case_driver_aFileFilterRunsOnlyTheCasesTheDeltaOwns() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # Two paths a delta could carry: the script one case declares, and a file below the directory another declares.
  out=$(LOOP_CONF="$conf" bash "$driver" --files 'tools/loop/gate.sh tools/loop/tests/fixtures/scenarios/one' 2>&1); status=$?
  assert_eq "0" "$status" "a file set that names cases runs them: $out"
  # The pool runs the selected cases at once, so the log's order is the order they finished in and not the order they
  # were selected in: what the selection owes is the set it ran (issue #260).
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "stub#ownsFixtureDir
stub#ownsGate" "$ran" "only the cases the delta's files declare ran"
  assert_contains "$out" "selected 2 of 4 cases" "and the selection is stated against the declared set: $out"
  assert_contains "$out" "all 2 cases passed" "with the count the run actually made: $out"

  # …and the same selection is what `--list` answers, without running anything.
  : > "$STUB_RUN_LOG"
  out=$(LOOP_CONF="$conf" bash "$driver" --list --files tools/loop/run.sh 2>/dev/null)
  assert_eq "stub#ownsRun" "$out" "the list is the file filter's cases and no others"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "and listing runs none of them"

  # A core token that names a directory owns the paths below it (issue #1104): a split puts the suite's cases files
  # beside one another, so the set's core side is the directory they live in, and a delta to a file inside it owes
  # the whole set rather than being refused for naming no declared case.
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_CORE_DIR_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  : > "$STUB_RUN_LOG"
  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/loop/tests/cases/run.sh 2>&1); status=$?
  assert_eq "0" "$status" "a path below a core directory is not refused: $out"
  assert_eq "4" "$(wc -l < "$STUB_RUN_LOG")" "the whole set ran for a path below a core directory: $out"
  assert_contains "$out" "selected 4 of 4 cases" "and the selection is the whole set: $out"
  return 0
}
case_driver_aFileSetThatNamesNoCaseIsRefused() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # A path that exists nowhere in the declaration — the typo a caller makes — and one that exists in the tree and
  # belongs to no case: both are the same refusal, because the answer that must not be a pass is "nothing was
  # selected".
  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/nobody-owns-this.sh 2>&1); status=$?
  assert_eq "2" "$status" "a file set that names no case is refused: $out"
  assert_contains "$out" "names no case of the 4 declared" "and the refusal names what it could not resolve: $out"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "no case ran"

  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/loop/tests/loop-cases.sh 2>&1); status=$?
  assert_eq "2" "$status" "a path in the tree that no case declares is the same refusal: $out"
  return 0
}
case_driver_anEmptyDeltaIsStatedWhenTheCallerAllowsIt() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # A real delta the case set does not declare — an application path, which no case reaches. With the flag it is a
  # statement carrying the file set and the declared set it selected against, and no case runs.
  out=$(LOOP_CONF="$conf" bash "$driver" --allow-empty \
    --files app/src/main/java/com/naviveylin/MainActivity.kt 2>&1); status=$?
  assert_eq "0" "$status" "an empty delta the caller declared is not a failure: $out"
  assert_contains "$out" "LOOP-SELFTEST: no case declares the delta" "and it is stated, not swallowed: $out"
  assert_contains "$out" "files: app/src/main/java/com/naviveylin/MainActivity.kt" "naming the file set it read: $out"
  assert_contains "$out" "0 of 4 declared" "and the declared set it selected against: $out"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "no case ran"

  # The same file set without the flag is the refusal, byte for byte: a caller that has not said it expects emptiness
  # cannot be told by the driver that emptiness is what it found.
  out=$(LOOP_CONF="$conf" bash "$driver" \
    --files app/src/main/java/com/naviveylin/MainActivity.kt 2>&1); status=$?
  assert_eq "2" "$status" "the same file set without the flag is still refused: $out"
  assert_contains "$out" "names no case of the 4 declared" "with the refusal it always printed: $out"
  assert_eq "" "$(cat "$STUB_RUN_LOG")" "and neither invocation ran a case"

  # The flag is about the intersection and never about the selection: a file set that does name a case still runs it.
  out=$(LOOP_CONF="$conf" bash "$driver" --allow-empty --files tools/loop/gate.sh 2>&1); status=$?
  assert_eq "0" "$status" "a delta that owes a case runs it under the flag: $out"
  assert_eq "stub#ownsGate" "$(cat "$STUB_RUN_LOG")" "and the case it names is the one that ran"
  assert_contains "$out" "selected 1 of 4 cases" "with the selection stated as the flag narrowed nothing: $out"
  return 0
}
case_driver_aCoreFileOwesEveryCase() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"

  # Every engine script sources the library and the profile, so a delta to one of them is owed the whole set however
  # narrow the declarations are — the rule the nested cases file declares with `loop_case_core_files`.
  out=$(LOOP_CONF="$conf" bash "$driver" --files tools/loop/lib.sh 2>&1); status=$?
  assert_eq "0" "$status" "a core file runs the suite: $out"
  assert_eq "4" "$(wc -l < "$STUB_RUN_LOG")" "every declared case ran for a core file: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "selected 4 of 4 cases" "and the statement says the whole set: $out"
  return 0
}
case_driver_aHunkInACaseBodySelectsThatCaseOnly() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf nest base ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_HUNK_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  nest="$d/nested"
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  git -C "$nest" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nest" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nest" rev-parse HEAD)

  # One line added inside a case body, and nothing else in the tree: the delta is that case's and no other's.
  sed '/^case_stub_ownsGate() {$/a\  # a line the delta adds inside one case body' \
    "$nest/tools/loop/tests/loop-cases.sh" > "$d/cases.sh" || fail "could not edit the nested cases file"
  mv "$d/cases.sh" "$nest/tools/loop/tests/loop-cases.sh"

  out=$( cd "$nest" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta inside a case body runs: $out"
  assert_eq "stub#ownsGate" "$ran" "only the case the hunk sits in ran, not the whole set: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "the case file's hunks name 1 case(s): stub#ownsGate" \
    "and the selection names the case the hunk sits in: $out"
  return 0
}
case_driver_aHunkOutsideEveryCaseBodyOwesEveryCase() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf nest base ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_HUNK_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  nest="$d/nested"
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  git -C "$nest" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nest" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nest" rev-parse HEAD)

  # One line added to the helper both cases call: it sits in no case body, so the leg stays whole.
  sed '/^stub_ran() {$/a\  # a line the delta adds to the helper both cases call' \
    "$nest/tools/loop/tests/loop-cases.sh" > "$d/cases.sh" || fail "could not edit the nested cases file"
  mv "$d/cases.sh" "$nest/tools/loop/tests/loop-cases.sh"

  out=$( cd "$nest" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta in shared code runs the suite: $out"
  assert_eq "stub#ownsGate
stub#ownsRun" "$ran" "a hunk outside every case body owes every case: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "selected 2 of 2 cases" "and the statement says the whole set: $out"
  return 0
}
case_driver_aHunkInEachOfTwoCasesFilesSelectsBothCases() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested driver conf base ran out status
  d=$(scratch)
  mkdir -p "$d/tmp" || fail "could not create the nested suite's directory"
  nested=$(nested_tree "$d")
  driver="$nested/tools/loop/tests/loop-selftest.sh"
  mkdir -p "$nested/tools/loop/tests/cases" || fail "could not create the second cases file's directory"
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#one')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_case_core_files() { printf '%s\n' "tools/loop/tests/loop-cases.sh tools/loop/tests/cases/second.sh"; }
stub_ran() { printf '%s\n' "$1" >> "$STUB_RUN_LOG"; }
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#one') fn=case_stub_one ;;
    'stub#two') fn=case_stub_two ;;
  esac
  "$fn"
}
case_stub_one() {
  # files: tools/loop/gate.sh
  stub_ran "stub#one"
}
CASES
  cat > "$nested/tools/loop/tests/cases/second.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#two')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
case_stub_two() {
  # files: tools/loop/run.sh
  stub_ran "stub#two"
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$conf" \
    || fail "could not write the loop configuration"
  printf '%s\n' 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh tools/loop/tests/cases/second.sh"' >> "$conf"

  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  git -C "$nested" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nested" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nested" rev-parse HEAD)

  # One line added inside the body each file holds, and nothing else in the tree: the delta is the two cases' and no
  # other's, so a run that names one of them or the whole set is the defect this case exists for.
  sed '/^case_stub_one() {$/a\  # a line the delta adds inside a case body' \
    "$nested/tools/loop/tests/loop-cases.sh" > "$d/one.sh" || fail "could not edit the first cases file"
  mv "$d/one.sh" "$nested/tools/loop/tests/loop-cases.sh"
  sed '/^case_stub_two() {$/a\  # a line the delta adds inside a case body' \
    "$nested/tools/loop/tests/cases/second.sh" > "$d/two.sh" || fail "could not edit the second cases file"
  mv "$d/two.sh" "$nested/tools/loop/tests/cases/second.sh"

  out=$( cd "$nested" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta that lands in two cases files runs: $out"
  assert_eq "stub#one
stub#two" "$ran" "the case each file's hunk sits in ran, and neither file's other cases: $out"
  assert_contains "$out" "the cases files' hunks name 2 case(s)" \
    "and the narrowed leg names the two cases it read, not one file's: $out"
  return 0
}
case_driver_theFastTierSkipsTheGroupsTheProjectDeclaresSlow() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf fast slow all out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_TIER_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  # The project's declaration, the one fact this case is about: `slowg` is the group whose cases assert a wait.
  printf '\nLOOP_CASE_SLOW_GROUPS="slowg"\n' >> "$conf" || fail "could not declare the slow group"

  fast=$( cd "$d/nested" && LOOP_CONF="$conf" bash "$driver" --tier fast --list 2>"$d/fast.err" ); status=$?
  assert_eq "0" "$status" "the fast tier lists: $fast"
  assert_eq "stub#tierFast" "$fast" "the fast tier leaves the slow group out: $fast"
  assert_contains "$(cat "$d/fast.err")" "tier fast" "and the line names the tier it ran: $(cat "$d/fast.err")"

  slow=$( cd "$d/nested" && LOOP_CONF="$conf" bash "$driver" --tier slow --list 2>/dev/null ); status=$?
  assert_eq "0" "$status" "the slow tier lists: $slow"
  assert_eq "slowg#tierSlow" "$slow" "the slow tier selects only the slow group: $slow"

  all=$( cd "$d/nested" && LOOP_CONF="$conf" bash "$driver" --list 2>/dev/null ); status=$?
  assert_eq "0" "$status" "the default tier lists: $all"
  assert_eq "stub#tierFast
slowg#tierSlow" "$all" "and the default is the whole set, so a caller that names no tier is unchanged: $all"
  return 0
}
case_driver_aPartlyPricedSetIsProjectedAtItsDearestCase() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf out status priced costs
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_COST_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  # The figure table lives under the suite's scratch root (the driver unsets `LOOP_STATE_FILE` so a case never inherits a
  # run's state, issue #1009), and the nested conf points that root at `$d/tmp`.
  costs="$d/tmp/selftest-costs.tsv"
  # The set measured once, so the table carries every figure and the digests match the ones the next run computes.
  priced=$( cd "$d/nested" && LOOP_CONF="$conf" bash "$driver" --times 2>&1 ); status=$?
  assert_eq "0" "$status" "the priced run completes: $priced"
  [ -s "$costs" ] || fail "the priced run wrote no figure table: $priced"
  # Then the table is cut back to one case, which is the state the issue is about: a case nobody has measured since it
  # was written or moved.
  awk -F'\t' '$1 == "stub#ownsCostA"' "$costs" > "$d/costs.one" \
    || fail "the table could not be cut to one case: $(cat "$costs")"
  [ -s "$d/costs.one" ] || fail "the table holds no figure for the measured case: $(cat "$costs")"
  mv "$d/costs.one" "$costs"

  # The whole set now: one case priced, two not. The projection counts the two at their group's dearest — the one
  # figure the table holds — so a ceiling below the total is a refusal, which it could not be while the partly priced
  # set ran unbounded (issue #1398).
  out=$( cd "$d/nested" && LOOP_CONF="$conf" LOOP_SELFTEST_SET_MAX_SECONDS=1 \
    bash "$driver" --jobs 1 2>&1 ); status=$?
  assert_eq "2" "$status" "a partly priced set over the ceiling is refused: $out"
  assert_contains "$out" "set estimated: 2 of 3 case(s) carry no figure" \
    "and the line states measured from estimated: $out"
  assert_contains "$out" "LOOP-SELFTEST-SET: a projection of" \
    "and the refusal names the projection: $out"
  return 0
}
case_driver_aCaseWhoseArmMovedOwesThatCase() {
  # files: tools/issues/ tools/loop/tests/loop-case-index.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf nest base ran out status
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_INDEX_CASES") || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  nest="$d/nested"
  export STUB_RUN_LOG="$d/ran.log"; : > "$STUB_RUN_LOG"
  # The index the two stub cases are declared in and dispatched from: its rows and its arms are one case per line.
  printf '%s\n' "$STUB_INDEX_TABLE" > "$nest/tools/loop/tests/loop-case-index.sh" \
    || fail "could not write the nested index"
  git -C "$nest" add -A >/dev/null 2>&1 || fail "could not stage the nested tree"
  git -C "$nest" -c user.email=case@example.invalid -c user.name=case commit -qm base >/dev/null 2>&1 \
    || fail "could not commit the nested tree's base"
  base=$(git -C "$nest" rev-parse HEAD)

  # One line touched inside one arm of the index, and nothing else: the delta is that case's and no other's. The index
  # is a core token, so without the narrowing this hunk would owe every case (issue #1399).
  sed "/^    'stub#ownsGate')/s/\$/ # the delta touches this arm/" \
    "$nest/tools/loop/tests/loop-case-index.sh" > "$d/index.sh" || fail "could not edit the nested index"
  mv "$d/index.sh" "$nest/tools/loop/tests/loop-case-index.sh"

  out=$( cd "$nest" && LOOP_CONF="$conf" bash "$driver" --from-git "$base" 2>&1 ); status=$?
  ran=$(sort "$STUB_RUN_LOG")
  assert_eq "0" "$status" "a delta inside one arm of the index runs: $out"
  assert_eq "stub#ownsGate" "$ran" \
    "only the case whose arm the hunk sits in ran, not the whole set: $(cat "$STUB_RUN_LOG")"
  assert_contains "$out" "the case index's hunks name 1 case(s): stub#ownsGate" \
    "and the selection names the case the arm belongs to: $out"
  return 0
}
case_driver_everyCaseDeclaresTheFilesItCanReach() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local declared name files body p tok helper hfiles missing=""
  declared=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the driver could not print the declared file set: $declared"

  covers() { # covers <declared set> <path>
    local t
    for t in $1; do
      [ "$t" = '*' ] && return 0
      case "$t" in
        */) case "$2" in "$t"*) return 0 ;; esac ;;
        *) [ "$t" = "$2" ] && return 0 ;;
      esac
    done
    return 1
  }
  # A path with a `..` segment is read as the normalised form the declaration was written with.
  normalise() {
    local q="$1"
    while case "$q" in *'/../'*) true ;; *) false ;; esac; do
      q="${q%%/../*}/${q#*/../}"
    done
    printf '%s' "$q"
  }

  while IFS=$'\t' read -r name files; do
    [ -n "$name" ] || continue
    case "$files" in '<undeclared>'|'') missing="$missing $name(no-declaration)"; continue ;; esac
    body=$(awk -v fn="case_${name%%#*}_${name#*#}" '
      $0 == fn "() {" { seen = 1; next }
      seen && /^\}$/ { exit }
      seen { print }
    ' "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-cases.sh")
    # What the body names, read the way the declaration was: the engine's own variables resolved to their paths, a
    # directory named as one (a case that builds a throwaway project owns the fixture directory, not its files).
    while IFS= read -r p; do
      [ -n "$p" ] || continue
      p=$(normalise "$p")
      if [ -d "$LOOP_PROJECT_ROOT/$p" ]; then p="$p/"; fi
      [ -e "$LOOP_PROJECT_ROOT/${p%/}" ] || continue
      covers "$files" "$p" || missing="$missing $name:$p"
    done < <(printf '%s\n' "$body" | loop_case_body_paths)
    # What it reaches by calling a helper, which starts a script the body never names.
    while IFS='|' read -r helper hfiles; do
      [ -n "$helper" ] || continue
      printf '%s\n' "$body" | grep -qE "(^|[^A-Za-z0-9_.-])$helper([^A-Za-z0-9_-]|\$)" || continue
      for p in $hfiles; do covers "$files" "$p" || missing="$missing $name:$p($helper)"; done
    done < <(loop_case_helper_files)
    # …and every token it declares is a path this tree has, so a renamed script is a red case rather than a
    # selection that silently matches nothing.
    for tok in $files; do
      [ "$tok" = '*' ] && continue
      [ -e "$LOOP_PROJECT_ROOT/${tok%/}" ] || missing="$missing $name:$tok(no-such-path)"
    done
  done <<< "$declared"

  [ -z "$missing" ] || fail "a case does not declare what it can be reached by:$missing"
  return 0
}
case_driver_aCaseWithNoSelectionRowIsRefused() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#kept')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "$1" in
    'stub#kept') fn=case_stub_kept ;;
    'stub#lost') fn=case_stub_lost ;;
  esac
  "$fn"
}
case_stub_kept() {
  # files: tools/loop/gate.sh
  :
}
case_stub_lost() {
  # files: tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh
  :
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)

  out=$(LOOP_CONF="$conf" bash "$driver" --case 'stub#kept' 2>&1); status=$?
  assert_eq "1" "$status" "a cases file whose body has no row is refused, never read as a whole suite: $out"
  assert_contains "$out" 'case stub#lost has a body in loop-cases.sh and no row in LOOP_SHELL_CASES' \
    "and the refusal names the case no selection reaches: $out"
  assert_not_contains "$out" 'PASS ' "and no case runs, so the row that survived cannot read as the suite: $out"
  return 0
}
case_driver_anArmTableInASecondFileIsCompared() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf index out status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#kept' 'stub#lost')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
case_stub_kept() {
  # files: tools/loop/gate.sh
  :
}
case_stub_lost() {
  # files: tools/loop/run.sh
  :
}
. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"
CASES
) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  index="$d/nested/tools/loop/tests/loop-case-index.sh"

  # The arm table in the second file reaches both rows, so the one case this run selects runs through it.
  cat > "$index" <<'ARMS'
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#kept') fn=case_stub_kept ;;
    'stub#lost') fn=case_stub_lost ;;
  esac
  "$fn"
}
ARMS
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'stub#kept' 2>&1); status=$?
  assert_eq "0" "$status" "an arm table in a second file is accepted: $out"
  assert_contains "$out" 'PASS ' "and the case it names runs through it: $out"

  # One arm removed from that second file is the row no filter can reach, which the scan must refuse rather than skip.
  cat > "$index" <<'ARMS'
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#kept') fn=case_stub_kept ;;
  esac
  "$fn"
}
ARMS
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'stub#kept' 2>&1); status=$?
  assert_eq "1" "$status" "a lost arm in the second file is refused, never skipped: $out"
  assert_contains "$out" 'stub#lost is a row of LOOP_SHELL_CASES with no dispatch arm' \
    "and the refusal names the row nothing reaches: $out"
  assert_not_contains "$out" 'PASS ' "and no case runs, so the surviving arm cannot read as the suite: $out"
  return 0
}
case_driver_aSecondCasesFileIsVisibleToBothStartUpReaders() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out status
  d=$(scratch)
  mkdir -p "$d/tmp" || fail "could not create the nested suite's directory"
  nested=$(nested_tree "$d")
  mkdir -p "$nested/tools/loop/tests/cases" || fail "could not create the second cases file's directory"
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#one')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  local fn
  case "$1" in
    'stub#one') fn=case_stub_one ;;
    'stub#two') fn=case_stub_two ;;
  esac
  "$fn"
}
case_stub_one() {
  # files: tools/loop/gate.sh
  :
}
CASES
  cat > "$nested/tools/loop/tests/cases/second.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#two')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
case_stub_two() {
  # files: tools/loop/run.sh
  :
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$conf" \
    || fail "could not write the loop configuration"
  printf '%s\n' 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh tools/loop/tests/cases/second.sh"' >> "$conf"

  # The row the second file declares is a row of the suite: `--list` prints it, which it cannot if only the first file
  # was sourced, and the comparison accepts the union because both rows have a body in the file that declares them.
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1); status=$?
  assert_eq "0" "$status" "a profile naming two cases files is accepted: $out"
  assert_contains "$out" 'stub#one' "and the first file's case is listed: $out"
  assert_contains "$out" 'stub#two' "and the case only the second file declares is listed too: $out"
  assert_not_contains "$out" 'no row in LOOP_SHELL_CASES' "the two files' rows and bodies compare as one set: $out"

  # The declaration map is handed the same set: the second file's case answers with the files its own body declares,
  # where a reader over one path leaves it `<undeclared>` and a `--files` selection over it names nothing.
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" --case-files 2>&1); status=$?
  assert_eq "0" "$status" "the declaration map is read over both files: $out"
  assert_contains "$out" "$(printf 'stub#two\ttools/loop/run.sh')" \
    "and the second file's case declares the file its body names: $out"
  assert_not_contains "$out" '<undeclared>' "with no case left undeclared: $out"

  # One file is the *default* set — the profile that names no cases file at all — so a profile that names it and a
  # profile that names nothing must read the same: the default is that one file, byte for byte, in both start-up readers.
  # The repository's own profile names every group file (issue #1130), so the default configuration is made by dropping
  # that line rather than by copying the profile whole.
  one="$d/one.conf"; bare="$d/bare.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$one" \
    || fail "could not write the one-file configuration"
  printf '%s\n' 'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh"' >> "$one"
  sed -e "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" -e '/^LOOP_CASE_FILES=/d' "$LOOP_CONF" > "$bare" \
    || fail "could not write the default configuration"
  same_list=$(diff <(LOOP_CONF="$one" bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1) \
    <(LOOP_CONF="$bare" bash "$nested/tools/loop/tests/loop-selftest.sh" --list 2>&1))
  assert_eq '' "$same_list" "the default set is the one file the suite has today, byte for byte: $same_list"
  same_decl=$(diff <(LOOP_CONF="$one" bash "$nested/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    <(LOOP_CONF="$bare" bash "$nested/tools/loop/tests/loop-selftest.sh" --case-files 2>&1))
  assert_eq '' "$same_decl" "in the declaration map too: $same_decl"
  return 0
}
case_driver_everyEngineFileHasOneOwner() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_source_owner_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every file an engine script sources is a script the table names"

  d=$(scratch)
  printf ':\n' > "$d/sourced.sh"
  printf 'run.sh\t10\t-\t-\t-\t-\n' > "$d/layout.tsv"
  printf 'source "$here/sourced.sh"\n' > "$d/run.sh"
  out=$(layout_source_owner_refusals "$d")
  assert_contains "$out" "sourced.sh is sourced by an engine script and has no row" \
    "a sourced file with no row is refused, by name: $out"
  printf 'run.sh\t10\t-\t-\t-\t-\nsourced.sh\t10\t2\t-\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_source_owner_refusals "$d")
  assert_eq "" "$out" "a row for the sourced file is what the case asks for"
  return 0
}
case_driver_aPhaseIsDeclaredRunningOrWaiting() {
  # files: tools/loop/ tools/loop/phases.tsv
  local table name mode waiting="" bad=""
  table="$LOOP_ENGINE/phases.tsv"
  # Every row declares the mode, and the vocabulary is the two words the entry reads (issue #1402): `running` for the
  # phases the run drives and `waiting` for the ones it is beside. A row that names neither leaves a slot the entry
  # cannot free, and a gate or a review round that says `running` is a wait holding the only slot there is.
  while IFS=$'\t' read -r name _owner _reads _writes _statuses _order mode; do
    case "$name" in ''|'#'*) continue ;; esac
    case "${mode:-}" in
      running) ;;
      waiting) waiting="$waiting $name" ;;
      *) bad="$bad${bad:+, }$name(${mode:-none})" ;;
    esac
  done < "$table"
  assert_eq "" "$bad" "every phase row declares running or waiting, and no row declares another word"
  assert_eq "gate review" "$(printf '%s\n' $waiting | sort -u | tr '\n' ' ' | sed 's/ $//')" \
    "the phases the run is beside are the two it waits on: $waiting"
  # …and the column is the header's: a table whose header stops naming it is a table nobody can read it from.
  awk -F'\t' '$1 == "# name" && $7 == "mode" { found = 1 } END { exit(found ? 0 : 1) }' "$table" ||
    fail "phases.tsv does not name the mode column in its header"
  return 0
}
case_driver_thePhasesACaseReachedAreRecorded() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/run.sh
  local d p trace engine status rows
  d=$(scratch); p="$d/project"; mkdir -p "$p/.pi/issue-loop"
  git -C "$p" init -q || fail "could not start this case's throwaway repository"
  trace="$d/phases.tsv"
  # This case's run is the engine's own event shape: it reports two boundaries (`gate` twice) into the run's
  # event file and refuses with the engine's status (2). It is the run `run_loop` starts, so what is recorded
  # is what the engine wrote, not what a helper guessed from the call it made (issue #1778).
  engine="$d/engine"; mkdir -p "$engine"
  cat > "$engine/run.sh" <<'RUN'
printf '%s\n' \
  '{"kind":"progress","phase":"gate","elapsed":"1s","what":"gate"}' \
  '{"kind":"progress","phase":"prescreen","elapsed":"0s","what":"prescreen"}' \
  '{"kind":"progress","phase":"gate","elapsed":"2s","what":"gate"}' \
  >> "$PWD/.pi/issue-loop/run-events.jsonl"
exit 2
RUN
  unset LOOP_RUN_EVENTS
  LOOP_ENGINE="$engine" LOOP_CASE_NAME='driver#probe' LOOP_CASE_PHASES="$trace" \
    run_loop "$p" > "$d/out" 2>&1
  status=$?
  assert_eq "2" "$status" "a refused run keeps its exit status after the trace write: $(cat "$d/out")"
  rows=$(sort "$trace" 2>/dev/null | tr '\n' ';')
  assert_eq "driver#probe	gate;driver#probe	prescreen;" "$rows" \
    "each phase the run reported is recorded once, under the case's own name"
  # A missing trace table answers "no trace": no rows, no failure, and no file created.
  rm -f "$trace"
  LOOP_CASE_NAME='driver#probe' LOOP_CASE_PHASES="" loop_case_record_phases "$p" \
    || fail "a case with no trace table is a failure, and it must not be"
  [ -e "$trace" ] && fail "a missing trace table must not be created by the write"
  return 0
}
case_driver_anOwnedFunctionIsInItsOwnersFile() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/phases.tsv
  local out d
  out=$(layout_owned_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every function is defined in the file whose row owns it, and only there"

  d=$(scratch)
  printf 'one_fn() { :; }\ntwo_fn() { :; }\n' > "$d/a.sh"
  printf 'true\n' > "$d/b.sh"
  printf 'a.sh\t10\t1\t-\tone_fn\t-\nb.sh\t10\t2\t-\ttwo_fn\t-\n' > "$d/layout.tsv"
  out=$(layout_owned_refusals "$d")
  assert_contains "$out" "a.sh defines two_fn and its row does not own it" \
    "a function its file does not own is refused, by name: $out"
  assert_contains "$out" "b.sh owns two_fn and does not define it" \
    "and an owner whose function is elsewhere is refused too: $out"
  printf 'a.sh\t10\t1\t-\tone_fn two_fn\t-\nb.sh\t10\t2\t-\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_owned_refusals "$d")
  assert_eq "" "$out" "each function in its own row's cell is what the case asks for"

  # A phase is performed by the file its row names, so a row whose owner holds no function of its own names a file
  # for no reason — the phase table would then describe the entry's lines without naming a body behind any of them
  # (issue #1183).
  out=$(phases_owner_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every phase is owned by a file that holds a function of its own"

  printf 'one_fn() { :; }\n' > "$d/a.sh"
  printf ':\n' > "$d/b.sh"
  printf 'a.sh\t10\t1\t-\tone_fn\t-\nb.sh\t10\t2\t-\t-\t-\n' > "$d/layout.tsv"
  printf 'name\towner\treads\twrites\tstatuses\torder\none\ta.sh\t-\t-\tone\t1\ntwo\tb.sh\t-\t-\ttwo\t2\n' > "$d/phases.tsv"
  printf 'progress one "x"\nprogress two "y"\n' > "$d/run.sh"
  out=$(phases_owner_refusals "$d")
  assert_contains "$out" "two is owned by b.sh, which holds no function of its own" \
    "a phase owned by a file with no body is refused, by name: $out"
  printf 'b_fn() { :; }\n' > "$d/b.sh"
  printf 'a.sh\t10\t1\t-\tone_fn\t-\nb.sh\t10\t2\t-\tb_fn\t-\n' > "$d/layout.tsv"
  out=$(phases_owner_refusals "$d")
  assert_eq "" "$out" "an owner that holds a function is what the case asks for"
  return 0
}
case_driver_aKindIsEmittedOnlyByItsOwner() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_kind_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every kind a file prints is a kind its row owns, and every kind it owns it prints"

  d=$(scratch)
  printf 'one_fn() {\n  progress item "one"\n}\n' > "$d/a.sh"
  printf 'one_fn() {\n  progress gate "two"\n}\n' > "$d/b.sh"
  printf 'a.sh\t10\t1\t-\tone_fn\tgate\nb.sh\t10\t2\t-\tone_fn\titem\n' > "$d/layout.tsv"
  out=$(layout_kind_refusals "$d")
  assert_contains "$out" "a.sh emits item and its row does not own that kind" \
    "a kind an emitter's row does not own is refused, by name: $out"
  assert_contains "$out" "b.sh owns the kind item and emits it nowhere" \
    "and an owned kind the file never prints is refused too: $out"
  printf 'a.sh\t10\t1\t-\tone_fn\titem\nb.sh\t10\t2\t-\tone_fn\tgate\n' > "$d/layout.tsv"
  out=$(layout_kind_refusals "$d")
  assert_eq "" "$out" "each kind in its own emitter's cell is what the case asks for"
  return 0
}
case_driver_everyPrintOnlySiteIsConverted() {
  # files: tools/loop/ tools/loop/events.tsv tools/loop/layout.tsv
  local out d
  out=$(print_site_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every line the run prints is an emit, a rendering one owns, or a value handed to a file or a caller"

  # …and every kind an engine file emits is a row of the vocabulary, read here because the two halves are one rule: a
  # site converted to `loop_emit` with a kind nobody declared stops the run on its first call (exit 3) instead of printing
  # anything, and that is a whole run lost to a missing row. Measured 2026-12-19: #1499's `forge_merge_pending` emitted
  # `forge-merge-pending`, the vocabulary held no such kind, and the run ended at 14:30:02 with no stop reason written.
  out=$(grep -ohE 'loop_emit [a-z][a-z0-9-]*' "$LOOP_ENGINE"/*.sh 2>/dev/null | awk '{ print $2 }' | sort -u |
    while IFS= read -r kind; do
      [ -n "$kind" ] || continue
      awk -F'\t' -v k="$kind" '$0 !~ /^#/ && $1 == k { found = 1 } END { exit found ? 0 : 1 }' "$LOOP_ENGINE/events.tsv" ||
        printf '%s\n' "$kind"
    done)
  assert_eq "" "$out" "every kind an engine file emits is a row of the vocabulary"

  d=$(scratch)
  printf 'run-start\titems:num\tagent-issue-loop: items=%s\n' > "$d/events.tsv"
  printf 'one.sh\t10\t1\t-\t-\t-\n' > "$d/layout.tsv"
  # The entry sources the chain, so the chain is what the rule reads (issue #1503): a row with an order is not scanned
  # for itself, it is scanned because `run.sh` sources it.
  printf 'source "$here/one.sh"\n' > "$d/run.sh"
  printf 'one() {\n  printf \047the run started with %%s items\\n\047 3\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_contains "$out" "one.sh:2" \
    "a print site the record does not carry is named by file and line: $out"
  assert_contains "$out" "$(printf 'one.sh:2\tone\t')" "and by the function it sits in: $out"

  printf 'one() {\n  loop_emit run-start items=3\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_eq "" "$out" "an emit site is not a print site, and the run's own file prints nothing here"

  # The two syntactic classes the case admits: a printf whose output is a file, and one handed to another command.
  printf 'one() {\n  printf \047items=%%s\\n\047 3 >> "$2"\n  printf \047%%s\\n\047 3 | jq .\n  n=$(printf \047%%03d\047 3)\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_eq "" "$out" "a print that writes a file, is piped, or is substituted composes a value and is admitted"

  # …and the same line to a stream is a line the run makes visible, which the admission must not swallow.
  printf 'one() {\n  printf \047items=%%s\\n\047 3 >&2\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_contains "$out" "one.sh:2" "a line printed to stderr is no more recorded than one printed to stdout: $out"

  # A rendering the vocabulary declares is one emit owns: `loop_note` prints another process's text.
  printf '# renderers\tloop_note\nkind\tfields\tformat\nrun-start\titems:num\tagent-issue-loop: items=%%s\n' > "$d/events.tsv"
  printf 'loop_note() {\n  printf \047%%s\\n\047 "$*" >&2\n}\n' > "$d/one.sh"
  out=$(print_site_refusals "$d")
  assert_eq "" "$out" "a declared rendering owns its printf"

  # …but a declaration naming a function no file the run is made of defines grants that licence to nothing.
  printf '# renderers\tloop_note loop_relay\nkind\tfields\tformat\nrun-start\titems:num\tagent-issue-loop: items=%%s\n' > "$d/events.tsv"
  out=$(print_site_refusals "$d")
  assert_contains "$out" "loop_relay" "a declared rendering the engine does not define is refused, by name: $out"
  return 0
}
case_driver_aDeclarationNamingAnUnknownFileFails() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/tests/loop-selftest.sh
  local out d declared
  declared=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the driver could not print the declared file set: $declared"
  out=$(printf '%s\n' "$declared" | layout_declaration_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every engine file a case declares is a name the layout table carries"

  d=$(scratch)
  printf 'run.sh\t10\t-\t-\t-\t-\n' > "$d/layout.tsv"
  out=$(printf 'stub#aCase\ttools/loop/run.sh tools/loop/nope.sh\n' | layout_declaration_refusals "$d")
  assert_contains "$out" "stub#aCase declares tools/loop/nope.sh, which layout.tsv does not carry" \
    "a declaration naming an unknown engine file is refused, with the case and the token: $out"
  out=$(printf 'stub#aCase\ttools/loop/run.sh tools/loop/tests/fixtures/\n' | layout_declaration_refusals "$d")
  assert_eq "" "$out" "a fixture directory and a declared row are not refused"
  return 0
}
case_driver_theSelectionFollowsTheOwner() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/tests/loop-selftest.sh
  local all own declared named n_all n_own
  all=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --list 2>/dev/null) \
    || fail "the driver could not list its cases"
  own=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --list --files tools/loop/evidence.sh 2>/dev/null) \
    || fail "the driver could not list the cases a delta to evidence.sh selects"
  n_all=$(printf '%s\n' "$all" | grep -c .)
  n_own=$(printf '%s\n' "$own" | grep -c .)
  [ "$n_own" -gt 0 ] || fail "a delta naming tools/loop/evidence.sh selects no case at all"
  [ "$n_own" -lt "$n_all" ] || fail "the selection for tools/loop/evidence.sh is the whole suite ($n_all cases)"

  # …and the cases it selects are the ones whose declaration names that file, so the narrow selection is the
  # declaration's doing and not the driver's.
  declared=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the driver could not print the declared file set: $declared"
  # A declaration of the engine's directory reaches every file in it, so it selects the owner's file too.
  named=$(printf '%s\n' "$declared" | awk -F'\t' '
    { n = split($2, t, " "); for (i = 1; i <= n; i++) if (t[i] == "tools/loop/evidence.sh" || t[i] == "tools/loop/") { print $1; break } }
  ' | sort)
  assert_eq "$named" "$(printf '%s\n' "$own" | sort)" "the owner's cases are the cases that declare it"
  return 0
}
case_driver_theMovedEngineBehavesAsItDid() {
  # files: tools/loop/ tools/loop/layout.tsv
  local d order owned loaded f
  d=$(scratch)
  order=$(layout_rows "$LOOP_ENGINE" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $3 "\t" $1 }' | sort -n | cut -f2)
  [ -n "$order" ] || fail "the table declares no order, so there is no chain to load"
  {
    printf 'set -uo pipefail\nhere=%s\n' "'$LOOP_ENGINE'"
    for f in $order; do printf 'source "$here/%s"\n' "$f"; done
    printf 'declare -F | awk %s\n' "'{print \$3}'"
  } > "$d/load.sh"
  loaded=$(bash "$d/load.sh" 2>"$d/load.err") || fail "the declared chain does not load: $(cat "$d/load.err")"
  assert_eq "" "$(cat "$d/load.err")" "the chain loads in one shell and says nothing on stderr"

  # Every function the chain's rows own is defined once it loads: a body the move left behind in the entry, or a
  # file the order reads late enough to lose one, is red here. The behaviour proof itself is the whole suite, whose
  # run this change's evidence cites — a case cannot run the suite it is a case of.
  owned=$(layout_rows "$LOOP_ENGINE" | awk -F'\t' '$3 ~ /^[0-9]+$/ { print $5 }' | tr ' ' '\n' | grep -v -- '-' | sort -u)
  assert_eq "" "$(comm -23 <(printf '%s\n' "$owned") <(printf '%s\n' "$loaded" | sort -u))" \
    "every function the chain's rows own is defined once the chain loads"
  return 0
}
case_driver_everyEngineScriptIsInTheTable() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/phases.tsv
  local out d
  out=$(layout_table_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "the table and the engine's scripts agree in both directions"

  # …and the rule it just passed is not vacuous: a script the table does not carry is named, and so is a row the engine
  # has no file for. Two lines of fixture are what turns "the suite is green" into "the suite can say no".
  d=$(scratch)
  printf ':\n' > "$d/a.sh"
  printf ':\n' > "$d/b.sh"
  printf 'a.sh\t10\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_table_refusals "$d")
  assert_contains "$out" "b.sh is an engine script with no row" "a script with no row is refused, by name: $out"
  printf 'a.sh\t10\t-\t-\nb.sh\t10\t-\t-\ngone.sh\t10\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_table_refusals "$d")
  assert_contains "$out" "gone.sh names a file the engine does not have" \
    "a row without a script is refused, by name: $out"

  # The phase table is the same rule for the entry's own lines (issue #1183): one row per line the entry prints with
  # `progress`, `note` excluded, and an owner that is an engine script the table carries and never the entry.
  out=$(phases_row_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every phase the entry prints has a row, and every row names an engine script as its owner"

  printf 'one_fn() { :; }\n' > "$d/x.sh"
  printf 'run.sh\t10\t-\t-\t-\t-\nx.sh\t10\t-\t-\tone_fn\t-\n' > "$d/layout.tsv"
  printf 'name\towner\treads\twrites\tstatuses\torder\nx\tx.sh\t-\t-\tx\t1\n' > "$d/phases.tsv"
  printf 'progress x "one"\n' > "$d/run.sh"
  out=$(phases_row_refusals "$d")
  assert_eq "" "$out" "one row for one site, owned by a script the table carries, is accepted"
  printf 'progress x "one"\nprogress x "two"\n' > "$d/run.sh"
  out=$(phases_row_refusals "$d")
  assert_contains "$out" "phases.tsv: 1 row(s) and the entry prints 2 phase line(s)" \
    "a phase line with no row is refused, by count: $out"
  printf 'progress x "one"\n' > "$d/run.sh"
  printf 'name\towner\treads\twrites\tstatuses\torder\nx\trun.sh\t-\t-\tx\t1\n' > "$d/phases.tsv"
  out=$(phases_row_refusals "$d")
  assert_contains "$out" "the row x names the entry as its owner" \
    "a row owned by the entry is refused, by name: $out"
  return 0
}
case_driver_noEngineFileExceedsItsBound() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_bound_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every engine file is inside the bound its row records"

  d=$(scratch)
  printf 'one\ntwo\nthree\n' > "$d/a.sh"
  printf 'a.sh\t2\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh is 3 lines, past its bound of 2" \
    "a file past its bound is refused with its count and its bound: $out"
  # A file inside its bound is not refused, so the case is about the number and not about the fixture.
  printf 'a.sh\t3\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_eq "" "$out" "a file exactly at its bound is inside it"
  return 0
}
case_driver_aFileWithoutABoundIsRefused() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  d=$(scratch)
  printf 'one\ntwo\n' > "$d/a.sh"

  printf 'a.sh\t\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh carries no usable bound (none)" "a row with no bound is refused: $out"
  assert_not_contains "$out" "is 2 lines" "and the file is not read as unbounded: $out"

  printf 'a.sh\t0\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh carries no usable bound (0)" "a bound of zero is refused: $out"

  printf 'a.sh\tx\t-\t-\n' > "$d/layout.tsv"
  out=$(layout_bound_refusals "$d")
  assert_contains "$out" "a.sh carries no usable bound (x)" "a bound that is not a number is refused: $out"
  return 0
}
case_driver_aNameAssignedTwiceIsRefused() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'shared_thing=2\n' > "$d/b.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/c.sh"
  out=$(layout_shared_awk "$d" doubles)
  assert_contains "$out" "shared_thing is assigned by a.sh and by b.sh, and c.sh reads it" \
    "a name two files assign while a third reads it is refused, naming the name and both files: $out"
  # One assigner is the ordinary shape and is not refused: `shared.tsv` is what declares it.
  printf 'other_thing=1\n' > "$d/a.sh"
  printf 'printf "%%s\\n" "$other_thing"\n' > "$d/c.sh"
  out=$(layout_shared_awk "$d" doubles)
  assert_eq "" "$out" "a name one file assigns is not the ambiguity this refusal is about"
  return 0
}
case_driver_anUndeclaredReadIsRefused() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/b.sh"

  printf '# name\tassigned by\tread by\n' > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_contains "$out" "shared_thing is read by b.sh and no row declares it" \
    "a read the declaration does not list is refused, naming the name and the file: $out"

  # …and a row the files no longer share is the same refusal from the other side.
  printf 'gone\tb.sh\tc.sh\n' > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_contains "$out" "gone is declared and no file a second one reads assigns it" \
    "a stale row is refused, by name: $out"
  return 0
}
case_driver_aLocalIsNotAShareOfAnotherFilesName() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  # One file assigns the name; the other reads its own `local` of the same spelling. The two are not one name, so the
  # declaration owes no row — the rule the header states and the mention pass used to miss.
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'reader() {\n  local shared_thing=""\n  printf "%%s\\n" "$shared_thing"\n}\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "" "$out" "a read inside the function that declares the name local is not a share: $out"

  # …and a file's own loop counter is its own, whatever another file calls its column-0 assignment.
  printf 'counted=1\n' > "$d/a.sh"
  printf 'walk() {\n  for counted in one two; do printf "%%s\\n" "$counted"; done\n}\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "" "$out" "a for-loop variable is the file's own counter, not a share: $out"
  return 0
}
case_driver_aQuotedProgramIsNotAShellRead() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'col=1\n' > "$d/a.sh"
  # A jq program opened on one line and closed on the next: the name is spelled on the second line, inside the run, so
  # the shell never scans it and it is not a read.
  {
    printf 'render() {\n'
    printf "  jq 'select(.issue == 1)\n"
    printf "    | select(.count == \$col)' \"\$1\"\n"
    printf '}\n'
  } > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "" "$out" "a name inside a single-quoted run is not read, on any line of the run: $out"
  return 0
}
case_driver_aCallInPipelinePositionIsARead() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d row
  d=$(scratch)
  printf 'shared_fn() { :; }\n' > "$d/a.sh"
  row=$'shared_fn\ta.sh\tb.sh'
  # A list separator opens a command, so the name after it is at a command position: a pipeline stage, the second
  # operand of `&&` and of `||`, and the command after `;`. The word in front of the name is the previous command's
  # last one, which is exactly why a derivation that reads the separator as whitespace loses the call (#963).
  printf 'printf "%%s\\n" x | shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call in pipeline position is a read of the name: $out"
  printf 'true && shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call after && is a read of the name: $out"
  printf 'false || shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call after || is a read of the name: $out"
  printf 'true; shared_fn\n' > "$d/b.sh"
  out=$(layout_shared_awk "$d" rows)
  assert_eq "$row" "$out" "a call opened by ; is a read of the name: $out"
  # …and the derivation the declaration is compared against accepts the row such a read owes, in both directions: the
  # row alone cannot be the fix, because a census that cannot see the read refuses the row as one nothing assigns.
  printf '%s\n' "$row" > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_eq "" "$out" "the row a pipeline read owes is accepted, in both directions: $out"
  return 0
}
case_driver_theSharedNamesAreDeclared() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/shared.tsv
  local out
  out=$(layout_shared_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "the declaration equals the names the engine's files share, in both directions"
  return 0
}
case_driver_theReaderOrderIsNotPartOfTheComparison() {
  # files: tools/loop/ tools/loop/shared.tsv
  local out d
  d=$(scratch)
  printf 'shared_thing=1\n' > "$d/a.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/b.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/c.sh"
  printf 'printf "%%s\\n" "$shared_thing"\n' > "$d/d.sh"
  # The reader column is a set. A row written in descending order declares the same share as one written in
  # ascending order, so the comparison sorts both sides and reads no order as a disagreement (#1048).
  printf '# one row per name\nshared_thing\ta.sh\td.sh c.sh b.sh\n' > "$d/shared.tsv"
  out=$(layout_shared_refusals "$d")
  assert_eq "" "$out" "the reader column's order is not part of the comparison: $out"
  return 0
}
case_driver_theSourceOrderIsDeclared() {
  # files: tools/loop/ tools/loop/layout.tsv tools/loop/phases.tsv
  local out d
  out=$(layout_order_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every engine script sources the declared order"

  d=$(scratch)
  printf 'a_fn() { :; }\n' > "$d/a.sh"
  printf 'b_fn() { :; }\n' > "$d/b.sh"
  printf 'run.sh\t10\t-\t-\na.sh\t10\t1\t-\nb.sh\t10\t2\t-\n' > "$d/layout.tsv"
  printf 'source "$here/a.sh"\nsource "$here/b.sh"\n' > "$d/run.sh"
  out=$(layout_order_refusals "$d")
  assert_eq "" "$out" "an entry that sources the declared order is accepted"
  printf 'source "$here/b.sh"\nsource "$here/a.sh"\n' > "$d/run.sh"
  out=$(layout_order_refusals "$d")
  assert_contains "$out" 'run.sh sources "b.sh a.sh" and the table declares "a.sh b.sh"' \
    "an entry that sources them in another order is refused: $out"

  # A second entry, which is what the state's split gave the engine (issue #1503): the order is one list with the
  # entry's chain at its head and a later block a second script sources. A block nobody sources, and a hole in the
  # head, are the two ways that shape can be wrong, so both are refused here.
  printf 'source "$here/a.sh"\nsource "$here/b.sh"\n' > "$d/run.sh"
  printf 'source "$here/a.sh"\nsource "$here/c.sh"\n' > "$d/second.sh"
  printf 'c_fn() { :; }\n' > "$d/c.sh"
  printf 'run.sh\t10\t-\t-\n\na.sh\t10\t1\t-\n\nb.sh\t10\t2\t-\n\nc.sh\t10\t3\t-\n' > "$d/layout.tsv"
  out=$(layout_order_refusals "$d")
  assert_eq "" "$out" "a second entry sourcing a later block of the order is accepted"
  printf 'source "$here/a.sh"\n' > "$d/second.sh"
  out=$(layout_order_refusals "$d")
  assert_contains "$out" 'c.sh carries order 3 and no script sources it' \
    "an ordered row no script sources is refused, by name: $out"
  printf 'source "$here/a.sh"\nsource "$here/c.sh"\n' > "$d/second.sh"
  printf 'source "$here/b.sh"\n' > "$d/run.sh"
  out=$(layout_order_refusals "$d")
  assert_contains "$out" 'run.sh sources "b.sh" and the table declares "a.sh"' \
    "a hole in the entry's own head is refused: $out"

  # `order` is a position among the entry's own phase lines and not a line number, so it is read against the sites
  # themselves (issue #1183): the row at position i carries order i and the name the entry prints at site i.
  out=$(phases_order_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "every row's order names the site it stands for, in the entry's own order"

  printf 'one_fn() { :; }\n' > "$d/a.sh"
  printf 'name\towner\treads\twrites\tstatuses\torder\na\ta.sh\t-\t-\ta\t1\nb\ta.sh\t-\t-\tb\t2\n' > "$d/phases.tsv"
  printf 'progress a "one"\nprogress b "two"\n' > "$d/run.sh"
  out=$(phases_order_refusals "$d")
  assert_eq "" "$out" "rows in the order the entry prints them are accepted"
  printf 'progress b "one"\nprogress a "two"\n' > "$d/run.sh"
  out=$(phases_order_refusals "$d")
  assert_contains "$out" "position 1 stands for a and the entry prints b there" \
    "a row whose name stands at another site is refused, by position: $out"
  printf 'name\towner\treads\twrites\tstatuses\torder\na\ta.sh\t-\t-\ta\t2\nb\ta.sh\t-\t-\tb\t1\n' > "$d/phases.tsv"
  out=$(phases_order_refusals "$d")
  assert_contains "$out" "a carries order 2 and stands at position 1" \
    "an order that is not the row's own position is refused, by name: $out"
  return 0
}
case_driver_aCallToALaterFilesFunctionFails() {
  # files: tools/loop/ tools/loop/layout.tsv
  local out d
  out=$(layout_call_refusals "$LOOP_ENGINE")
  assert_eq "" "$out" "no engine script calls a function of a file it has not sourced yet"

  d=$(scratch)
  printf 'later_fn() { :; }\n' > "$d/later.sh"
  printf 'run.sh\t10\t-\t-\nlater.sh\t10\t1\t-\ncaller.sh\t10\t2\t-\n' > "$d/layout.tsv"
  printf 'source "$here/later.sh"\n' > "$d/run.sh"
  printf 'source "$here/later.sh"\ncaller_fn() {\n  later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_eq "" "$out" "a call after the line that sources the defining file is accepted"

  printf 'caller_fn() {\n  later_fn\n}\nsource "$here/later.sh"\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it only sources at line 4" \
    "a call to a file sourced later is refused, naming the caller, the function and the file: $out"

  printf 'caller_fn() {\n  later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it never sources" \
    "a call to a file the caller never sources is refused: $out"
  # …and the call is the name at a command position whatever opens the command: a stage of a pipeline, and the
  # second operand of `&&`, are calls of it as much as the first word of a line is (#963).
  printf 'caller_fn() {\n  printf "%%s\\n" x | later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it never sources" \
    "a call in pipeline position to a file the caller never sources is refused: $out"
  printf 'caller_fn() {\n  true && later_fn\n}\n' > "$d/caller.sh"
  out=$(layout_call_refusals "$d")
  assert_contains "$out" "caller.sh calls later_fn at line 2, which later.sh defines and it never sources" \
    "a call after && to a file the caller never sources is refused: $out"
  return 0
}
case_driver_aSecondSuiteInOneRepositoryIsRefused() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d driver conf own_conf lock hold_log quick_log holder pid_a dead out status i
  d=$(scratch)
  # A nested suite over stub cases, run with this repository's *own* scratch root: that root, and the lock beside
  # it, is what two suites of one repository share and what the second one is refused by.
  mkdir -p "$d/tmp"
  nested_tree "$d" >/dev/null
  hold_log="$d/hold.log"; quick_log="$d/quick.log"
  cat > "$d/nested/tools/loop/tests/loop-cases.sh" <<CASES
LOOP_SHELL_CASES=('hold#sleeps' 'quick#a' 'quick#b')
loop_shell_cases() { printf '%s\n' "\${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "\$1" in
    hold#*) printf '%s\n' "\$1" >> "$hold_log"; sleep 30 ;;
    *) printf '%s\n' "\$1" >> "$quick_log" ;;
  esac
  return 0
}
CASES
  driver="$d/nested/tools/loop/tests/loop-selftest.sh"
  # This repository's own scratch root, so the nested suite is a suite of *this* repository; and a root of its own
  # for the lease below, so a locked root is never one another suite is standing in.
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$LOOP_TMP_DIR\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  own_conf="$d/own.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$d/tmp\"|" "$LOOP_CONF" > "$own_conf" || fail "could not write the loop configuration"
  lock="$LOOP_TMP_DIR/.loop-selftest.lock"

  # A *whole* suite holds this repository's lock, and only a live owner is one: when this invocation is such a
  # suite that is this suite, and when it runs one named case it holds nothing and starts the suite it needs — a
  # second suite in this repository, which is the deliberate reproduction the issue asks for.
  holder=""
  if [ -f "$lock/owner" ]; then
    holder=$(cut -d' ' -f1 < "$lock/owner" 2>/dev/null)
    case "$holder" in ''|*[!0-9]*) holder="" ;; esac
    [ -z "$holder" ] || kill -0 "$holder" 2>/dev/null || holder=""
  fi
  pid_a=""
  if [ -z "$holder" ]; then
    LOOP_CONF="$conf" bash "$driver" --group hold >/dev/null 2>&1 &
    pid_a=$!
    # The suite's own way out sweeps what stood under *its* scratch root, and this suite is parked in the
    # repository's root on purpose: a case that fails between here and the lease half below would leave it holding
    # this repository's lock, so the case ends it on every way out rather than on the one path that reaches the kill.
    # The pid is written into the trap rather than read from it: the trap runs when the case's subshell exits, which
    # is after the function that declared it returned, and a `local` read there is unset (the same trap the driver
    # documents for its own `tmp`).
    trap "kill -TERM $pid_a 2>/dev/null || true" EXIT
    # 200 × 0.1 s: about twenty times the start of a nested driver (a java version check and sourcing), measured
    # 2026-10-24 — the bound a red poll has to be read against.
    for i in $(seq 1 200); do
      holder=""
      [ -f "$lock/owner" ] && holder=$(cut -d' ' -f1 < "$lock/owner")
      [ "$holder" = "$pid_a" ] && break
      sleep 0.1
    done
    [ -n "$holder" ] || { kill -9 "$pid_a" 2>/dev/null; fail "the suite this case started never took the lock at $lock"; }
  fi

  # The second suite of this repository refuses before it runs a case, and the refusal names the process that holds
  # the lock, with the moment it took it.
  out=$(LOOP_CONF="$conf" bash "$driver" --group quick 2>&1); status=$?
  assert_eq "2" "$status" "a second suite in this repository refuses instead of running: $out"
  assert_contains "$out" "one suite per repository" "and the refusal names the rule: $out"
  # The owner as the lock records it: the refusal repeats the file rather than reformatting it, so this is the same
  # reading `cut` made above.
  assert_eq "$holder" "$(printf '%s\n' "$out" | sed -n 's/.*(owner \([0-9][0-9]*\)[ )].*/\1/p' | head -1)" \
    "and the refusal names the suite that holds $lock: $out"
  assert_eq "" "$(cat "$quick_log" 2>/dev/null)" "a refused suite ran no case"
  [ -f "$lock/owner" ] || fail "the refused suite removed the lock it did not take"

  # The selection decides, never a case's cost: one named case is one behaviour and runs while the lock is held,
  # and a pattern may select more than one, so it is a suite like any other.
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'quick#a' 2>&1); status=$?
  assert_eq "0" "$status" "one named case runs while a suite holds this repository: $out"
  assert_eq "quick#a" "$(cat "$quick_log")" "and it is the case that ran: $(cat "$quick_log")"
  out=$(LOOP_CONF="$conf" bash "$driver" --case 'quick#*' 2>&1); status=$?
  assert_eq "2" "$status" "a pattern that may select more than one case is a suite: $out"
  assert_eq "quick#a" "$(cat "$quick_log")" "and it ran no case either: $(cat "$quick_log")"

  # A suite ended by a signal no trap can catch leaves its lock behind, and a lock whose owner is gone is taken
  # over and named rather than refusing every suite that follows it — the lease `state#aDeadOwnersLockIsTakenOver`
  # already asserts of the run's own lock. This half stands in the root the nested suite resolves for itself, and
  # the suite that held this repository's lock is ended first.
  if [ -n "$pid_a" ]; then
    kill -TERM "$pid_a" 2>/dev/null
    wait "$pid_a" 2>/dev/null
    trap - EXIT   # the suite above is ended and waited for; a second signal to a reaped pid could be a reused one
  fi
  lock="$d/tmp/.loop-selftest.lock"
  mkdir -p "$lock"
  dead=999999999   # the ceiling of the pid space: a process that cannot be running
  printf '%s\n' "$dead" > "$lock/owner"
  out=$(LOOP_CONF="$own_conf" bash "$driver" --group quick 2>&1); status=$?
  assert_eq "0" "$status" "a lock whose owner is gone is taken over and the suite runs: $out"
  assert_contains "$out" "took over the lock" "the takeover is announced: $out"
  assert_contains "$out" "$dead" "and it names the process that is gone: $out"
  [ ! -e "$lock" ] || fail "the suite that took the lock over did not release it"
  assert_eq "quick#a
quick#b" "$(tail -2 "$quick_log" | sort)" "and the suite the lock was released for ran its cases: $(cat "$quick_log")"
  return 0
}
case_driver_noFixtureFifoIsOpenedWriteOnly() {
  # files: tools/loop/ tools/loop/tests/loop-cases.sh tools/loop/tests/cases/ tools/loop/loop.conf
  local src hits opens files rel o h
  # The fifo idiom lives in whichever cases file carries the group that uses it, so the check reads the whole declared set
  # (issue #1130) — reading one path is how it stopped finding the cases when their group moved out.
  files=$(grep -E '^LOOP_CASE_FILES=' "$LOOP_CONF" | tail -n 1 | sed -e 's/^[^"]*"//' -e 's/"$//')
  [ -n "$files" ] || files=tools/loop/tests/loop-cases.sh
  opens=0
  hits=""
  for rel in $files; do
    src="$LOOP_PROJECT_ROOT/$rel"
    [ -f "$src" ] || fail "a cases file the profile names is not where the check looks for it: $src"
    # The positive control: a check that finds no read-write open at all would pass on a tree that dropped the idiom
    # instead of one that wrote it, so the count is asserted over the whole set before the refusal.
    o=$(grep -c 'exec [0-9][0-9]*<> "\$fifo"' "$src" || true)
    opens=$(( opens + ${o:-0} ))
    # Comments name the rejected form on purpose (this very case explains it), so only code lines are read.
    h=$(grep -nE 'exec [0-9][0-9]*> *"\$' "$src" | grep -vE '^[0-9]+:[[:space:]]*#' | grep -vE 'exec [0-9][0-9]*<>' || true)
    [ -z "$h" ] || hits="$hits $rel:$h"
  done
  [ "$opens" -gt 0 ] || fail "no case holds a fixture fifo's writer side any more, so this check reads nothing: $files"
  [ -z "$hits" ] || fail "a case opens a fixture fifo write-only, so it waits for a reader that may never come:$hits"
  return 0
}
case_driver_theSuiteRunsItsCasesInAPool() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf out status overlap_width
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#one' 'stub#two' 'stub#three' 'stub#four')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  printf 'start %s\n' "$1" >> "$POOL_LOG"
  sleep 1
  printf 'stop %s\n' "$1" >> "$POOL_LOG"
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export POOL_LOG="$d/pool.log"

  # How wide the pool ran, read from the log's order: one `start` adds a running case, its `stop` takes it away, and
  # the largest count is the number that were running at the same moment.
  overlap_width() {
    awk '$1 == "start" { n++; if (n > max) max = n } $1 == "stop" { n-- } END { printf "%d", max }' "$1"
  }

  : > "$POOL_LOG"
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); status=$?
  assert_eq "0" "$status" "a suite of four stub cases passes: $out"
  assert_eq "4" "$(printf '%s\n' "$out" | grep -c '^PASS stub#')" "one PASS line per case: $out"
  assert_contains "$out" "loop-selftest: all 4 cases passed" "and the summary counts the whole selection: $out"
  assert_eq "4" "$(grep -c '^start ' "$POOL_LOG" || true)" "every case started: $(cat "$POOL_LOG")"
  total_ran=$(overlap_width "$POOL_LOG")
  [ "$total_ran" -ge 2 ] ||
    fail "the suite ran its cases one after another (at most $total_ran was running at any moment): $(cat "$POOL_LOG")"

  # …and the bound is real rather than "everything at once": one worker is one case at a time.
  : > "$POOL_LOG"
  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" --jobs 1 2>&1); status=$?
  assert_eq "0" "$status" "a suite bounded to one worker passes: $out"
  assert_eq "1" "$(overlap_width "$POOL_LOG")" "one worker runs one case at a time: $(cat "$POOL_LOG")"
  assert_contains "$out" "loop-selftest: all 4 cases passed" "and reports the same summary: $out"
  return 0
}
case_driver_aCaseThatBlocksIsEndedByItsOwnBound() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  # The nested suite is the library's own (`nested_suite`, the shape the filter cases use): it takes the stub case
  # library on stdin and answers the driver and the configuration it wrote. The bound is appended to that
  # configuration, which the driver sources after the project's, so the last assignment wins.
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#blocks' 'stub#after')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "$1" in
    stub#blocks) sleep 600 ;;
    stub#after) printf 'the case queued behind the bound ran\n' ;;
  esac
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=2\n' >> "$conf"
  # `--jobs 1`, because this case is about the bound itself: the bound a run applies follows its pool (issue #766), so
  # a case that asserts the printed "exceeded 2 s" asks for the serial run it measured.
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  [ "$status" -ne 124 ] || fail "the suite was still inside a case that never returned after 60 s: $out"
  assert_eq "1" "$status" "the suite fails on the case its own bound ended: $out"
  assert_contains "$out" "FAIL stub#blocks (exceeded 2 s)" "and the line names the case with the bound that ended it"
  assert_contains "$out" "PASS stub#after" "the case queued behind the bounded one ran"
  assert_contains "$out" "1 of 2 cases failed" "the summary counts the bounded case as a failure"
  return 0
}
case_driver_aCaseInsideItsBoundKeepsItsOwnVerdict() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#quick' 'stub#fails')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  case "$1" in
    stub#quick) sleep 1 ;;
    stub#fails) return 3 ;;
  esac
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=5\n' >> "$conf"
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  assert_eq "1" "$status" "the suite fails on the case that failed by itself: $out"
  assert_contains "$out" "PASS stub#quick" "a case inside its bound keeps its own pass"
  assert_contains "$out" "FAIL stub#fails" "and a case that failed inside its bound keeps its own failure"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c 'exceeded' || true)" "the bound answers neither of them"
  return 0
}
case_driver_aSuiteEndsInsideTheCeilingItsCallerNamed() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status started elapsed
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#slowOne' 'stub#slowTwo' 'stub#slowThree' 'stub#slowFour')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 6; }
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  # One worker, so the suite's own length is the sum of its cases and the ceiling falls inside it.
  printf 'LOOP_CASE_MAX_SECONDS=600\n' >> "$conf"
  started=$(date +%s)
  out=$(cd "$d" && LOOP_CONF="$conf" LOOP_CALL_CEILING_SECONDS=3 timeout 120 bash "$driver" --jobs 1 2>&1); status=$?
  elapsed=$(( $(date +%s) - started ))
  [ "$status" -ne 124 ] || fail "the suite was still running at the ceiling its caller named after 120 s: $out"
  assert_eq "1" "$status" "a suite its caller's ceiling cut is a failure, never a green suite: $out"
  assert_contains "$out" "LOOP-SUITE-CEILING: the caller's ceiling of 3s was reached — 1 of 4 cases started" \
    "the suite ends itself at the ceiling and names how much of the selection it covered: $out"
  assert_contains "$out" "3 never started" "and how many cases the ceiling left unrun: $out"
  assert_not_contains "$out" "all 4 cases passed" "a cut suite reports no green summary"
  [ "$elapsed" -lt 20 ] || fail "the suite outlived the ceiling its caller named: ${elapsed}s"
  # …and the other half of that THEN: the case that was still running goes with the suite, together with what it
  # started, and the suite's scratch tree goes too. The running case is a `sleep 6` in a process group of its own,
  # standing at a working directory under this case's scratch root — `loop_pids_under` is the reader of exactly that
  # (issue #213) — so a suite that ends only itself leaves one process and one tree behind, and both are counted here
  # rather than inferred from `$elapsed`. `loop_pids_under` reads `/proc`, so these two counts are a Linux bound: on a
  # platform without it the reader reports nothing and the pair says nothing either way.
  assert_eq "0" "$(loop_pids_under "$d" | grep -c . || true)" \
    "no process of a cut suite outlives it: $(loop_pids_under "$d" | tr '\n' ' ')"
  assert_eq "0" "$(find "$d/tmp" -mindepth 1 2>/dev/null | grep -c . || true)" \
    "and the cut suite removed its own scratch tree: $(find "$d/tmp" -mindepth 1 2>/dev/null | tr '\n' ' ')"
  return 0
}
case_driver_theCaseBoundScalesWithThePool() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#quick' 'stub#alsoQuick')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 1; }
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=600\n' >> "$conf"
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --print-bound --jobs 4 2>&1); status=$?
  assert_eq "0" "$status" "a pool of four keeps the suite green: $out"
  assert_contains "$out" "loop-selftest: 4 case(s) at a time, 2400 s per case" \
    "the bound a four-way run applies is the profile's value times the pool: $out"
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --print-bound --jobs 1 2>&1); status=$?
  assert_eq "0" "$status" "one case at a time keeps the suite green: $out"
  assert_contains "$out" "loop-selftest: 1 case(s) at a time, 600 s per case" \
    "and a serial run keeps the profile's own value, unmultiplied: $out"
  return 0
}
case_driver_aCeilingTheSuiteFitsInsideChangesNothing() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#quick' 'stub#alsoQuick')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { sleep 1; }
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=600\n' >> "$conf"
  out=$(cd "$d" && LOOP_CONF="$conf" LOOP_CALL_CEILING_SECONDS=600 timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  assert_eq "0" "$status" "a ceiling the selection fits inside leaves the suite green: $out"
  assert_contains "$out" "PASS stub#quick" "every case keeps its own verdict"
  assert_contains "$out" "loop-selftest: all 2 cases passed" "and the suite reports the summary it always reported: $out"
  assert_eq "0" "$(printf '%s\n' "$out" | grep -c 'LOOP-SUITE-CEILING' || true)" "the ceiling answered nothing"
  # The ceiling's watcher sleeps for the whole of it (`loop-selftest.sh`'s `ceiling_watch`), so a suite that ends
  # inside its ceiling is the case where `on_exit` has something to end: without that one `loop_end_group` the guard
  # leaves a `sleep 600` at this scratch root for ten minutes. So the THEN is counted, not assumed: no process, and
  # no scratch tree (issue #692).
  assert_eq "0" "$(loop_pids_under "$d" | grep -c . || true)" \
    "a suite that ends inside its ceiling leaves no process behind: $(loop_pids_under "$d" | tr '\n' ' ')"
  # …and the one file a run leaves by design is its cost record and not a scratch tree (issue #1146).
  assert_eq "selftest-costs.tsv " "$(find "$d/tmp" -mindepth 1 -maxdepth 1 2>/dev/null | sed -e "s|^$d/tmp/||" | sort | tr '\n' ' ')" \
    "only the row per case it measured stays beside the scratch root: $(find "$d/tmp" -mindepth 1 2>/dev/null | tr '\n' ' ')"
  return 0
}
case_driver_aRunningCasePrintsItsOwnLines() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d out driver conf status
  d=$(scratch)
  out=$(nested_suite "$d" <<'CASES'
LOOP_SHELL_CASES=('stub#slow')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  printf 'a line from a case that has not ended\n'
  sleep 600
}
CASES
  ) || fail "could not build the nested suite"
  driver=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'LOOP_CASE_MAX_SECONDS=3\n' >> "$conf"
  # `--jobs 1`: the bound a run applies follows its pool (issue #766), and this case asserts the 3 s it measured.
  out=$(cd "$d" && LOOP_CONF="$conf" timeout 60 bash "$driver" --jobs 1 2>&1); status=$?
  [ "$status" -ne 124 ] || fail "the suite was still inside the printing case after 60 s: $out"
  assert_contains "$out" "stub#slow| a line from a case that has not ended" \
    "the running case's own line reaches the suite's output, prefixed with the case"
  assert_contains "$out" "FAIL stub#slow (exceeded 3 s)" "and the case's bound still answers it"
  return 0
}
case_driver_aCaseThatLeavesAProcessBehindIsSweptWithIt() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf out status pid alive i
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#leavesOne' 'stub#watchesForIt')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  local i pid alive
  # The root the driver gives this case, which is what the case's own trees are created under (`scratch()`), and
  # what the case's sweep reads: a driver that runs its cases at once must hand each of them one of its own.
  [ -n "${LOOP_CASE_TMP:-}" ] || { printf 'the driver hands the case no scratch root of its own\n'; return 1; }
  case "$1" in
    stub#leavesOne)
      # The two things the suite's sweep reads and a group signal cannot reach: a process in a group of its own, at a
      # working directory inside this case's own scratch root.
      set -m
      ( cd "$LOOP_CASE_TMP" && exec sleep 300 ) &
      printf '%s' "$!" > "$SWEEP_PID"
      : > "$SWEEP_DONE"
      ;;
    stub#watchesForIt)
      for i in $(seq 1 400); do [ -f "$SWEEP_DONE" ] && break; sleep 0.05; done
      [ -f "$SWEEP_PID" ] || { printf 'the first case never recorded the process it left behind\n'; return 1; }
      pid=$(cat "$SWEEP_PID")
      alive=1
      for i in $(seq 1 200); do
        kill -0 "$pid" 2>/dev/null || { alive=0; break; }
        sleep 0.05
      done
      [ "$alive" -eq 0 ] || {
        printf 'the process a case left at its own scratch root was still running when the next case ran (pid %s)\n' "$pid"
        return 1
      }
      ;;
  esac
  return 0
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export SWEEP_PID="$d/sweep-pid" SWEEP_DONE="$d/sweep-done"

  out=$(LOOP_CONF="$conf" bash "$nested/tools/loop/tests/loop-selftest.sh" 2>&1); status=$?
  assert_eq "0" "$status" "a suite whose case leaves a process behind still passes: $out"
  assert_contains "$out" "PASS stub#watchesForIt" "and the case that watched for it passed: $out"
  [ -f "$SWEEP_PID" ] || fail "the first stub case never recorded the process it left behind: $out"
  pid=$(cat "$SWEEP_PID")
  case "$pid" in ''|*[!0-9]*) fail "the first stub case recorded no pid: $(cat "$SWEEP_PID")" ;; esac
  alive=1
  for i in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || { alive=0; break; }
    sleep 0.1
  done
  [ "$alive" -eq 0 ] || { kill -9 "$pid" 2>/dev/null; fail "the process the case left behind outlived the suite (pid $pid)"; }
  return 0
}
case_driver_noEventCarriesACoordinate() {
  # files: tools/loop/events.tsv
  local out
  # The field's own name is what a reader sees before the type it carries, so the check reads the names: a row that
  # declares `lat:num` declares a position, and the type column (`num`) is what a value arrives as either way.
  out=$(sed -n 's/^[^#][^\t]*\t\([^\t]*\)\t.*/\1/p' "$LOOP_ENGINE/events.tsv" | tr '+' '\n' |
    grep -E '^(lat|latitude|lon|long|longitude|lng|pixel|pixels|px|magnification|zoom|accuracy|bearing):')
  assert_eq "" "$out" "no vocabulary row declares a position-shaped field"
}
case_driver_theMovedGroupsLiveInTheirOwnFiles() {
  # files: tools/loop/loop.conf tools/loop/tests/ tools/loop/tests/loop-cases.sh tools/loop/tests/cases/ tools/loop/tests/loop-case-index.sh tools/loop/tests/loop-selftest.sh
  local root cases_conf out run_out report_out
  root="$LOOP_PROJECT_ROOT"

  # The profile is what names the set, in the order the suite sources it (`tools/loop/loop.conf`): the cases file that
  # stayed comes first, and every group file the tree holds is named once and exists — a file the profile does not name is
  # a group whose cases no filter can reach, which is the failure this assertion exists for (issue #1130).
  cases_conf=$(grep -E '^LOOP_CASE_FILES=' "$LOOP_CONF" | tail -n 1)
  case "$cases_conf" in
    'LOOP_CASE_FILES="tools/loop/tests/loop-cases.sh '*) : ;;
    *) fail "the profile does not name the cases file that stayed first: $cases_conf" ;;
  esac
  named=$(printf '%s' "$cases_conf" | sed -e 's/^LOOP_CASE_FILES="//' -e 's/"$//' | tr ' ' '\n' | grep -v '^$' | sort)
  on_disk=$( (cd "$root/tools/loop/tests/cases" && ls *.sh) | sed 's#^#tools/loop/tests/cases/#' | sort)
  assert_eq "$on_disk" "$(printf '%s\n' "$named" | grep '^tools/loop/tests/cases/')" \
    "every group file the tree holds is named by the profile, and no other"
  while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    [ -f "$root/$rel" ] || fail "the profile names $rel and the tree does not hold it"
  done <<< "$named"

  # A moved file answers for its own group: its own `loop_shell_cases`, read in a shell of its own, is every row of
  # that group and no row of another — the rows are the declaration the file carries (issue #1108), read by group. The
  # run group is no longer one file but a run of chunks (issue #1106), so the group's answer is every chunk's, in the
  # profile's order, and the index no longer declares a single `run#` row to compare against.
  run_all=$(grep -E '^LOOP_CASE_FILES=' "$LOOP_CONF" | tail -n 1 | sed -e 's/^[^\"]*\"//' -e 's/\"$//')
  run_out=""
  for rel in $run_all; do
    case "$rel" in
      tools/loop/tests/cases/run-[0-9]*.sh)
        one=$( cd "$root" && bash -c ". \"$rel\"; loop_shell_cases" 2>&1 ) \
          || fail "$rel does not answer as a cases file on its own: $one"
        run_out="$run_out$one"$'\n' ;;
    esac
  done
  report_out=$( cd "$root" && bash -c '. tools/loop/tests/cases/report.sh; loop_shell_cases' 2>&1 ) \
    || fail "the report cases file does not answer as a cases file on its own: $report_out"
  assert_eq "$(printf '%s\n' "$run_out" | grep -c '^run#')" "$(printf '%s\n' "$run_out" | grep -c .)" \
    "the run chunks declare only rows of their own group"
  assert_eq "$(printf '%s\n' "$report_out" | grep -c '^report#')" "$(printf '%s\n' "$report_out" | grep -c .)" \
    "cases/report.sh declares only rows of its own group"
  assert_eq "$(printf '%s\n' "$(bash "$root/tools/loop/tests/loop-selftest.sh" --list | grep '^run#')" | grep -c .)" \
    "$(printf '%s\n' "$run_out" | grep -c .)" "and every run# row the suite lists is one of the chunks'"
  assert_eq "$(printf '%s\n' "$(bash "$root/tools/loop/tests/loop-selftest.sh" --list | grep '^report#')" | grep -c .)" \
    "$(printf '%s\n' "$report_out" | grep -c .)" "and every report# row is the file's"

  # An id a moved file holds is still selectable and still declares the files it could be affected by: the `# files:`
  # line its body carries is read after the move exactly as it was before, and no case reads back `<undeclared>`.
  out=$(bash "$root/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) || fail "the suite refused --case-files: $out"
  assert_contains "$out" 'run#aConvertedSiteRendersFromItsRecord' "a run# id is still declared by the suite"
  assert_contains "$out" 'report#theSpendIsWorkNotWaiting' "and so is a report# id"
  assert_eq 0 "$(printf '%s\n' "$out" | awk -F'\t' '$2 == "<undeclared>" { n++ } END { print n + 0 }')" \
    "no case reads back <undeclared> after the move"

  # The selection list is the union of the files the profile names, in its order, so a group move changes *which file*
  # lists a row, never that a row is listed once: a group's rows keep the order the index declared them in (the mover
  # takes that order, issue #1130), and the row the base opened with is still its group's first.
  out=$(bash "$root/tools/loop/tests/loop-selftest.sh" --list 2>&1) || fail "the suite refused --list: $out"
  assert_eq 'state#initAndShowRoundTrips' "$(printf '%s\n' "$out" | grep '^state#' | sed -n 1p)" \
    "the base's first state row still opens its group's listing"
  assert_eq 1 "$(printf '%s\n' "$out" | grep -cFx 'state#initAndShowRoundTrips')" \
    "and it is listed exactly once"
  assert_contains "$out" 'run#theQuotaSwitchIsExplicit' "a moved run# row is listed"
  assert_contains "$out" 'report#theSpendIsWorkNotWaiting' "a moved report# row is listed"
}
case_driver_theCaseIndexIsItsOwnFile() {
  # files: tools/loop/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/layout.tsv
  local index cases core first last

  index="$LOOP_ENGINE/tests/loop-case-index.sh"
  cases="$LOOP_ENGINE/tests/loop-cases.sh"

  [ -f "$index" ] || fail "the case index does not exist ($index): the declared set and the arm table are still in the cases file"

  # The two regions are in the index, and only there. The index holds no case body and no heredoc of its own, so its
  # own text is read plainly; the cases file writes nested suites in heredocs, so its *top level* is what is counted.
  assert_eq 1 "$(grep -cFx 'LOOP_SHELL_CASES=(' "$index")" "the declared set is in the index once"
  assert_eq 1 "$(grep -cFx 'loop_run_shell_case() {' "$index")" "the dispatcher is in the index once"
  assert_eq 0 "$(top_level_count "$index" '^case_[a-z]+_[A-Za-z]+[(][)] [{]')" "the index holds no case body"
  assert_eq 0 "$(top_level_count "$cases" '^LOOP_SHELL_CASES=[(]')" "the cases file no longer declares the set"
  assert_eq 0 "$(top_level_count "$cases" "^    '[a-z0-9-]*#[A-Za-z0-9]*') fn=case_")" \
    "and holds no arm table of its own: a second table is the read this move ended"
  assert_eq 1 "$(sed -n '1,40p' "$cases" | grep -cFx '. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"')" \
    "the cases file sources the index exactly once, at its top"

  # The suite's set is the index's plus each group file's: the row the base opened with is declared by its own group's
  # file (as its group's first, because the mover keeps the index's order), and this change's row is listed once.
  assert_eq "state#initAndShowRoundTrips" "$(sed -n '/^loop_shell_cases() {/,/^}/p' "$LOOP_ENGINE/tests/cases/state.sh" | grep -oE 'state#[A-Za-z0-9]+' | sed -n 1p)" \
    "the declared set still opens with the row it opened with, in its own group's file"
  assert_eq 1 "$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --list | grep -cFx 'driver#theCaseIndexIsItsOwnFile')" \
    "and the row this change added is listed exactly once"

  # The dispatcher reaches its rows: one arm per row in the index, and none at the cases file's top level (asserted
  # above), so which table the suite runs is not a question of the source order.
  assert_eq 1 "$(grep -cFx "    'state#initAndShowRoundTrips') fn=case_state_initAndShowRoundTrips ;;" "$index")" \
    "the first row is one arm in the index"
  assert_eq 1 "$(grep -cFx "    'driver#theCaseIndexIsItsOwnFile') fn=case_driver_theCaseIndexIsItsOwnFile ;;" "$index")" \
    "and so is the row this change added"

  # A delta to the index owes the whole suite: it is a core file beside the cases file.
  core=$(loop_case_core_files | tr ' ' '\n')
  printf '%s\n' "$core" | grep -qxF 'tools/loop/tests/loop-case-index.sh' \
    || fail "loop_case_core_files does not name the index: $(printf '%s ' $core)"

  # …and the table bounds it, so growth against the size this change wrote is a red case instead of a fact.
  layout_rows "$LOOP_ENGINE" | cut -f1 | grep -qxF 'tests/loop-case-index.sh' \
    || fail "tools/loop/layout.tsv carries no row for the index: $(layout_rows "$LOOP_ENGINE" | cut -f1 | tr '\n' ' ')"
  layout_rows "$LOOP_ENGINE" | awk -F'\t' '$1 == "tests/loop-case-index.sh" && $2 !~ /^[0-9]+$/' | grep -q . \
    && fail "the index's layout row carries no bound"
  return 0
}
case_driver_theCasesMoveWithoutARead() {
  # files: tools/loop/tests/ tools/loop/tests/split-cases.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/loop.conf
  local d tool ids_before ids_after files_named sums_before sums_after out
  d=$(scratch)
  tool=$LOOP_ENGINE/tests/split-cases.sh
  mkdir -p "$d/tools/loop/tests"
  printf 'LOOP_CASE_FILES=""\n' > "$d/tools/loop/loop.conf"
  # The fixture's bodies and its declared set are written with `printf`, so that no `case_<group>_<Name>() {` line of
  # the fixture is read as a body of this file by the driver's own scan.
  {
    printf 'LOOP_SHELL_CASES=(\n'
    for g in alpha beta gamma; do
      for n in One Two; do printf "  '%s#%s'\n" "$g" "$n"; done
    done
    printf ')\n'
  } > "$d/tools/loop/tests/loop-case-index.sh"
  : > "$d/tools/loop/tests/loop-cases.sh"
  for g in alpha beta gamma; do
    for n in One Two; do
      printf 'case_%s_%s() {\n  :\n}\n\n' "$g" "$n" >> "$d/tools/loop/tests/loop-cases.sh"
    done
  done
  ids_before=$(bash "$tool" --root "$d" --list | cut -f1 | sort)
  assert_eq 6 "$(printf '%s\n' "$ids_before" | wc -l)" "the fixture declares six cases"

  # The move: one group, its own file, and its ids still answering for the suite.
  out=$(bash "$tool" --root "$d" alpha) || fail "the move of one group failed: $out"
  [ -s "$d/tools/loop/tests/cases/alpha.sh" ] || fail "the moved group has no file of its own"
  if grep -q '^case_alpha_' "$d/tools/loop/tests/loop-cases.sh"; then
    fail "the moved bodies are still in the cases file"
  fi
  if grep -q 'alpha#' "$d/tools/loop/tests/loop-case-index.sh"; then
    fail "the moved rows are still in the index's declared set"
  fi
  ids_after=$(bash "$tool" --root "$d" --list | cut -f1 | sort)
  assert_eq "$ids_before" "$ids_after" "the set of case ids is identical after the move"

  # The two readings of the tree agree: the files `--list` names are the files `--case-files` names.
  files_named=$(bash "$tool" --root "$d" --case-files)
  assert_eq "tools/loop/tests/loop-cases.sh tools/loop/tests/cases/alpha.sh" "$files_named" \
    "the profile names the new file after the cases file"
  assert_eq "$(bash "$tool" --root "$d" --list | cut -f2 | sort -u)" \
    "$(printf '%s\n' $files_named | sort -u)" \
    "every id answers from a file the profile names, and no id from another one"

  # The declaration a moved file carries is its own bodies (issue #1138): one row per body, read back from the file
  # that received them, so the set the suite selects from is the set the file holds.
  assert_eq 2 "$(grep -c "^  printf '%s.n' 'alpha#" "$d/tools/loop/tests/cases/alpha.sh")" \
    "the moved file declares one row per body it holds"

  # Idempotent: a second run writes nothing at all.
  sums_before=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/tests/cases/alpha.sh" "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  out=$(bash "$tool" --root "$d" alpha) || fail "the second run refused: $out"
  case "$out" in 'nothing to do'*) ;; *) fail "the second run did not report nothing to do: $out" ;; esac
  sums_after=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/tests/cases/alpha.sh" "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  assert_eq "$sums_before" "$sums_after" "a second run on a split tree changes nothing"

  # `--all-but` takes the rest, and the group it keeps stays where it was.
  out=$(bash "$tool" --root "$d" --all-but beta) || fail "--all-but did not move the rest: $out"
  [ -s "$d/tools/loop/tests/cases/gamma.sh" ] || fail "--all-but did not move gamma"
  if ! grep -q '^case_beta_' "$d/tools/loop/tests/loop-cases.sh"; then
    fail "--all-but moved the group it was told to keep"
  fi
  if grep -q '^case_gamma_' "$d/tools/loop/tests/loop-cases.sh"; then
    fail "--all-but left a moved body in the cases file"
  fi
  assert_eq "$ids_before" "$(bash "$tool" --root "$d" --list | cut -f1 | sort)" \
    "the id set survives both moves"

  # A group the tree does not declare is a refusal, not a silent no-op.
  if bash "$tool" --root "$d" nosuchgroup >/dev/null 2>&1; then fail "an unknown group was accepted"; fi

  # The declared rows are read from the file that received the bodies (issue #1138). A body that closes on the line
  # carrying its last statement is one the pass never sees the end of — its end rule is the line `}` — so the next
  # group's bodies are written into the first group's file with it: a declaration written from the pass's own log names
  # one row for a file holding three bodies, and the suite would select one of them. The move is refused instead.
  rm -rf "$d/tools/loop/tests"
  mkdir -p "$d/tools/loop/tests"
  printf 'LOOP_CASE_FILES=""\n' > "$d/tools/loop/loop.conf"
  printf "LOOP_SHELL_CASES=('delta#One' 'epsilon#Two' 'epsilon#Three')\n" > "$d/tools/loop/tests/loop-case-index.sh"
  printf 'case_delta_One() {\n  :; }\n\ncase_epsilon_Two() {\n  :\n}\n\ncase_epsilon_Three() {\n  :\n}\n\n' \
    > "$d/tools/loop/tests/loop-cases.sh"
  assert_eq 3 "$(bash "$tool" --root "$d" --list | awk 'END{print NR}')" "the second fixture holds three bodies"
  sums_before=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  if out=$(bash "$tool" --root "$d" delta 2>&1); then
    fail "the move was accepted over a file declaring one row for three bodies: $out"
  fi
  case "$out" in *declares*) ;; *) fail "the refusal does not say what the file declares: $out" ;; esac
  if [ -e "$d/tools/loop/tests/cases/delta.sh" ]; then fail "the refused move left its group file behind"; fi
  sums_after=$(md5sum "$d/tools/loop/tests/loop-cases.sh" "$d/tools/loop/tests/loop-case-index.sh" \
    "$d/tools/loop/loop.conf" | awk '{print $1}' | tr '\n' ' ')
  assert_eq "$sums_before" "$sums_after" "a refused move restored the files it wrote"

  # The suite's reading of this tree is the tool's list: one set of ids, however it is asked for.
  assert_eq "$(bash "$tool" --list | cut -f1 | sort -u)" \
    "$(bash "$LOOP_ENGINE/tests/loop-selftest.sh" --list | sort -u)" \
    "the ids the tool lists are the ids the suite declares"
}
case_driver_aFixturesTextIsNotACaseBody() {
  # files: tools/loop/tests/ tools/loop/tests/split-cases.sh tools/loop/tests/loop-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/loop.conf tools/loop/gate.sh
  local d tool out
  d=$(scratch)
  tool=$LOOP_ENGINE/tests/split-cases.sh
  mkdir -p "$d/tools/loop/tests"
  printf 'LOOP_CASE_FILES=""\n' > "$d/tools/loop/loop.conf"
  cat > "$d/tools/loop/tests/loop-case-index.sh" <<'INDEX'
LOOP_SHELL_CASES=('alpha#One' 'beta#Two')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }
INDEX
  cat > "$d/tools/loop/tests/loop-cases.sh" <<'FIXTURE'
case_beta_Two() {
  # files: tools/loop/gate.sh
  :
}

# The nested suite this body writes: the `case_` line below is that suite's, not this file's.
case_alpha_One() {
  # files: tools/loop/gate.sh
  cat > "$LOOP_TMP_DIR/nested.sh" <<'NESTED'
case_alpha_Nested() {
  :
}
NESTED
  :
}

# The shape the tree's own fixtures use for the same purpose, as `stub#ownsGate` and its three siblings are written:
# a quoted assignment, whose text no shell runs as this file.
STUB_CASES='LOOP_SHELL_CASES=("alpha#One")
stub_ran() { printf '%s\n' "$1"; }
case_alpha_One() {
  :
}
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }'
FIXTURE

  assert_eq "alpha#One beta#Two " "$(bash "$tool" --root "$d" --list | cut -f1 | sort | tr '\n' ' ')" \
    "only the lines whose shell runs them as cases are ids"

  out=$(bash "$tool" --root "$d" alpha) || fail "the move was refused: $out"
  [ -s "$d/tools/loop/tests/cases/alpha.sh" ] || fail "the moved group has no file of its own"
  assert_eq 1 "$(grep -c '^case_alpha_One() {' "$d/tools/loop/tests/cases/alpha.sh")" \
    "the group's one real body moved to its own file"
  assert_contains "$(cat "$d/tools/loop/tests/cases/alpha.sh")" "NESTED
  :
}" \
    "the here-document's } ended no block: the body's own closing lines followed it into its file"
  # The here-document stands inside `case_alpha_One`'s body, so its text travels with that body: it is intact in one
  # file, its `}` did not end the block it stands in, and no copy of it was left behind as a body of the cases file.
  assert_eq 1 "$(grep -c '^case_alpha_Nested() {' "$d/tools/loop/tests/cases/alpha.sh")" \
    "the here-document's text travelled with the body that writes it"
  assert_eq 0 "$(grep -c '^case_alpha_Nested() {' "$d/tools/loop/tests/loop-cases.sh")" \
    "and none of it was left behind as a body of the cases file"
  assert_eq 1 "$(grep -c '^case_alpha_One() {' "$d/tools/loop/tests/loop-cases.sh")" \
    "the body the quoted assignment holds stayed in the string that holds it"
  assert_eq "alpha#One beta#Two " "$(bash "$tool" --root "$d" --list | cut -f1 | sort | tr '\n' ' ')" \
    "the id set is the same after the move"

  # The guard the item names, on the tree itself: the ids the tool prints are the ids the suite declares.
  assert_eq "$(bash "$LOOP_ROOT/tools/loop/tests/loop-selftest.sh" --list | sort | tr '\n' ' ')" \
    "$(bash "$LOOP_ROOT/tools/loop/tests/split-cases.sh" --list | cut -f1 | sort | tr '\n' ' ')" \
    "the tool prints the ids the suite declares"
}
case_driver_theGroupIsCutIntoChunksItCanBeReadIn() {
  # files: tools/loop/ tools/loop/tests/cases/ tools/loop/tests/chunk-cases.sh tools/loop/tests/loop-case-index.sh tools/loop/tests/loop-selftest.sh tools/loop/loop.conf
  local files rel rows bodies lines n lines_of listed want
  # The `run#` group is cut into chunks (issue #1106): the group was 9 151 lines, more than twice the context the largest
  # child may hold, so every item that touched one of its cases paid a read it could not finish. Each chunk must now be
  # inside the bound, declare exactly the rows whose bodies it carries, and the suite must list them in the profile's
  # order — the sequence the suite ran before the cut, because a cut that re-ordered the set changes behaviour behind the
  # appearance of a text move (issue #1130's lesson).
  files=$(grep -E '^LOOP_CASE_FILES=' "$LOOP_CONF" | tail -n 1 | sed -e 's/^[^"]*"//' -e 's/"$//')
  n=0
  for rel in $files; do
    case "$rel" in "tools/loop/tests/cases"/run-[0-9]*.sh) n=$((n + 1)) ;; esac
  done
  [ "$n" -gt 1 ] || fail "the run group is not cut into chunks the profile names: $(printf '%s ' $files)"

  for rel in $files; do
    case "$rel" in
      "tools/loop/tests/cases"/run-[0-9]*.sh)
        rows=$(sed -n '/^loop_shell_cases() {/,/^}/p' "$LOOP_PROJECT_ROOT/$rel" | grep -oE 'run#[A-Za-z0-9]+' | sort)
        bodies=$(grep -oE '^case_run_[A-Za-z0-9_]+' "$LOOP_PROJECT_ROOT/$rel" | sed -e 's/^case_run_/run#/' | sort)
        assert_eq "$bodies" "$rows" "the chunk $rel declares exactly the rows whose bodies it carries"
        lines=$(grep -c . "$LOOP_PROJECT_ROOT/$rel")
        [ "$lines" -le 1200 ] || fail "the chunk $rel is $lines lines, past the 1 200 its cut is bounded by"
        ;;
    esac
  done

  # The tool's reader and the suite agree about the set, and the suite's order is the profile's order of chunks — not
  # sorted, not the order of another group: that is what makes a chunk a slice rather than a reshuffle.
  assert_eq "$(bash "$LOOP_ROOT/tools/loop/tests/loop-selftest.sh" --list | sort)" \
    "$(bash "$LOOP_ROOT/tools/loop/tests/chunk-cases.sh" --list | cut -f1 | sort)" \
    "the cut tool and the suite read the same case files"
  listed=$(bash "$LOOP_ROOT/tools/loop/tests/loop-selftest.sh" --list | grep '^run#')
  want=$(for rel in $files; do
    case "$rel" in
      "tools/loop/tests/cases"/run-[0-9]*.sh) sed -n '/^loop_shell_cases() {/,/^}/p' "$LOOP_PROJECT_ROOT/$rel" | grep -oE 'run#[A-Za-z0-9]+' ;;
    esac
  done)
  assert_eq "$want" "$listed" "the suite lists the chunks' rows in the order the profile names them"
}
case_driver_aPoolWiderThanTheHostIsRefused() {
  # files: tools/loop/ tools/loop/tests/loop-selftest.sh
  local out status
  # The pool is a fact about the host, not a free number (issue #1145): the full set takes 883 s quiet at 16 workers and
  # 22 138 s under a load of 45–50, and on a loaded host the widest pool is the most flaky one — 25 `run#` cases failed
  # at `--jobs 8` on 2026-12-01 that all passed at `--jobs 4`. So a caller's number is honoured only up to what the host
  # offers; beyond it the suite refuses before a case is started, and names both numbers.
  out=$(LOOP_SELFTEST_NPROC=4 bash "$LOOP_ENGINE/tests/loop-selftest.sh" --jobs 8 --list 2>&1); status=$?
  assert_eq "2" "$status" "a pool wider than the host is refused: $out"
  assert_contains "$out" "--jobs 8 is more workers than this host offers (4 cores)" "the refusal names the number typed and the number the host offers: $out"
  assert_not_contains "$out" "driver#" "and no case was listed, so nothing was started: $out"

  # …and a pool the host can carry is taken as typed, without the derivation's arithmetic being applied to it.
  out=$(LOOP_SELFTEST_NPROC=4 LOOP_SELFTEST_LOAD1=3 bash "$LOOP_ENGINE/tests/loop-selftest.sh" --jobs 4 --print-pool 2>&1)
  assert_contains "$out" "pool 4 of the 4 core(s)" "a pool the host can carry is applied as typed: $out"
  return 0
}
case_driver_theDerivedPoolLeavesTheHostsLoadItsRoom() {
  # files: tools/loop/ tools/loop/tests/loop-selftest.sh
  local out
  # The count nobody typed is the one that must relate to the host: its cores, minus the load they already carry, and
  # never below two — a pool of one cannot finish the set inside the gate's own step bound (issue #1145).
  out=$(LOOP_SELFTEST_NPROC=16 LOOP_SELFTEST_LOAD1=0 bash "$LOOP_ENGINE/tests/loop-selftest.sh" --print-pool 2>&1)
  assert_contains "$out" "pool 8 of the 16 core(s) this host offers (load 0)" \
    "the derived pool is half the host, because a case is heavier than a core: $out"
  out=$(LOOP_SELFTEST_NPROC=16 LOOP_SELFTEST_LOAD1=5 bash "$LOOP_ENGINE/tests/loop-selftest.sh" --print-pool 2>&1)
  assert_contains "$out" "pool 3 of the 16 core(s) this host offers (load 5)" \
    "and the host's own load takes its room from that half: $out"
  out=$(LOOP_SELFTEST_NPROC=2 LOOP_SELFTEST_LOAD1=15 bash "$LOOP_ENGINE/tests/loop-selftest.sh" --print-pool 2>&1)
  assert_contains "$out" "pool 2 of the 2 core(s) this host offers (load 15)" \
    "and never falls below the floor of two, whatever the host carries: $out"
  return 0
}

# A nested suite whose cases carry figures, and whose every case declares one file of its own so that a case can move
# its own input (issue #1146). `case_files[]` is read from a case body, so unlike `driver_cost_probe` each case needs a
# body here, and the one file it declares is written beside the tree so a second run reads the same id. Prints
# "<driver>\n<conf>" as `nested_suite` does, and leaves what the cases recorded at "$d/ran".
driver_price_probe() { # <dir> <sleep seconds> <case name>... → "<driver>\n<conf>"
  local d="$1" nap="$2" nested cs out i g nm
  shift 2
  cs="$d/probe-cases.sh"
  {
    printf 'LOOP_SHELL_CASES=('
    for i in "$@"; do printf "'%s' " "$i"; done
    printf ')\n'
    printf 'loop_shell_cases() { printf "%%s\\n" "${LOOP_SHELL_CASES[@]}"; }\n'
    printf 'loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }\n'
    for i in "$@"; do
      g=${i%%#*}; nm=${i#*#}
      printf 'case_%s_%s() {\n' "$g" "$nm"
      printf '  # files: %s-%s.txt\n' "$g" "$nm"
      printf '  printf "%%s\\n" "%s" >> "%s/ran"\n' "$i" "$d"
      printf '  sleep %s\n' "$nap"
      printf '}\n'
    done
  } > "$cs" || fail "could not write the price probe's cases file"
  out=$(nested_suite "$d" < "$cs") || fail "could not build the price probe"
  nested="$d/nested"
  for i in "$@"; do
    g=${i%%#*}; nm=${i#*#}
    printf 'the input of %s\n' "$i" > "$nested/$g-$nm.txt" || fail "could not write a declared input"
  done
  printf '%s\n' "$out"
}

# A selection is priced from what its cases last cost before its first case starts, so a `tools/loop/**` item no longer
# pays for the set blind (issue #1146). The figures are the ones this suite already measured, kept beside its scratch
# root under the case id and the digest of the files the case's declaration names.
case_driver_theSetIsPricedBeforeItRuns() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out rc rows order
  d=$(scratch)
  out=$(driver_price_probe "$d" 1 alpha#one alpha#two) || fail "could not build the priced probe"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)

  # The measuring run: it records what its cases cost, and its own line is the subject of the last assertion below.
  : > "$d/ran"
  LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 >/dev/null 2>&1

  # The identical run that follows prices the same set before its first case's process group exists.
  : > "$d/ran"
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1); rc=$?
  assert_eq "0" "$rc" "an identical second run passes: $out"
  assert_contains "$out" "loop-selftest: set priced: 2 case(s) at 2 worker(s) — projection " \
    "the second run prices its set, naming the count and the pool it assumed: $out"
  order=$(printf '%s\n' "$out" | awk '/set priced:/ { if (!p) p = NR } /^PASS / { if (!f) f = NR } END { if (p && f && p < f) print "before" }')
  assert_eq "before" "$order" "and the projection precedes the first case's own line: $out"
  assert_eq "2" "$(awk 'END { print NR + 0 }' "$d/ran")" "with the whole selection run: $(cat "$d/ran")"

  rows=$(awk 'END { print NR + 0 }' "$d/tmp/selftest-costs.tsv" 2>/dev/null)
  assert_eq "2" "$rows" "and the measuring run left one row per case it measured: $(cat "$d/tmp/selftest-costs.tsv" 2>/dev/null)"
  assert_eq "0" "$(awk -F'\t' 'NF != 3 { bad++ } END { print bad + 0 }' "$d/tmp/selftest-costs.tsv" 2>/dev/null)" \
    "each row is a case, a digest and a figure: $(cat "$d/tmp/selftest-costs.tsv" 2>/dev/null)"

  # A selection no figure covers runs, and says that it is unpriced rather than stating a number it does not have.
  rm -f "$d/tmp/selftest-costs.tsv"
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1); rc=$?
  assert_eq "0" "$rc" "a selection with no figures runs: $out"
  assert_contains "$out" "loop-selftest: set unpriced: 2 of 2 case(s) carry no figure" \
    "and is stated as unpriced: $out"
  return 0
}

# A figure is reused only while the case's own inputs are unchanged: a case whose declared file moved is the one the
# selection names, and its old figure is not printed as the set's projection.
case_driver_aCaseWhoseInputsMovedIsUnpriced() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out priced
  d=$(scratch)
  out=$(driver_price_probe "$d" 0 alpha#one alpha#two) || fail "could not build the priced probe"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 >/dev/null 2>&1
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1)
  assert_contains "$out" "set priced: 2 case(s) at 2 worker(s)" \
    "both cases are priced while their inputs stand: $out"

  printf 'moved\n' > "$d/nested/alpha-one.txt" || fail "could not move the case's input"
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1)
  assert_contains "$out" "set estimated: 1 of 2 case(s) carry no figure" \
    "a case whose inputs moved is named as the one it cannot price: $out"
  assert_contains "$out" "(alpha#one)" "and the line names it: $out"
  priced=$(printf '%s\n' "$out" | awk '/set priced:/ { n++ } END { print n + 0 }')
  assert_eq "0" "$priced" "and the figure the case was recorded with is not printed for the set: $out"
  return 0
}

# The projection is the wall the pool implies and not the sum of the figures: the same figures read at two pools give two
# projections, the wider pool's the smaller, and each line names the pool it was computed for.
case_driver_theProjectionIsThePoolNotTheSum() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out2 out4 p2 p4
  d=$(scratch)
  out2=$(driver_price_probe "$d" 1 alpha#one alpha#two alpha#three alpha#four) || fail "could not build the priced probe"
  nested=$(printf '%s\n' "$out2" | sed -n 1p)
  conf=$(printf '%s\n' "$out2" | sed -n 2p)
  LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 4 >/dev/null 2>&1
  out2=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1)
  out4=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 4 2>&1)
  assert_contains "$out2" "set priced: 4 case(s) at 2 worker(s) — projection " \
    "the line names the pool it was computed for: $out2"
  assert_contains "$out4" "set priced: 4 case(s) at 4 worker(s) — projection " \
    "and the same selection at the wider pool is a line of its own: $out4"
  p2=$(printf '%s\n' "$out2" | sed -n 's/.* — projection \([0-9][0-9]*\.[0-9][0-9]\) s,.*/\1/p')
  p4=$(printf '%s\n' "$out4" | sed -n 's/.* — projection \([0-9][0-9]*\.[0-9][0-9]\) s,.*/\1/p')
  [ -n "$p2" ] && [ -n "$p4" ] || fail "both projections carry a figure: $out2 / $out4"
  assert_eq "wider" "$(awk -v a="$p2" -v b="$p4" 'BEGIN { print ((a + 0) > (b + 0) ? "wider" : "not-wider") }')" \
    "the wider pool is the smaller projection: $p2 s at 2 workers, $p4 s at 4"
  assert_eq "under" "$(awk -v a="$p4" 'BEGIN { print (a + 0) < 4 ? "under" : "over" }')" \
    "and the projection is the pool's wall, not the four seconds the figures add up to: $out4"
  return 0
}

# A selection that cannot fit the bound is refused before it is paid: exit 2, the bound, the projection, the dearest
# cases, no case's process group and no case's scratch tree.
case_driver_aSetOverItsBoundRunsNothing() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out rc
  d=$(scratch)
  out=$(driver_price_probe "$d" 1 alpha#one alpha#two alpha#three alpha#four) || fail "could not build the priced probe"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 4 >/dev/null 2>&1
  sed -i 's|^LOOP_SELFTEST_SET_MAX_SECONDS=.*|LOOP_SELFTEST_SET_MAX_SECONDS=1|' "$conf" || fail "could not lower the bound"
  : > "$d/ran"
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1); rc=$?
  assert_eq "2" "$rc" "a set whose projection exceeds the bound is refused with exit 2: $out"
  assert_contains "$out" "LOOP-SELFTEST-SET: a projection of " "the refusal names its projection: $out"
  assert_contains "$out" " at 2 worker(s) over the 1 s bound " "and the pool it assumed, over the bound it exceeded: $out"
  assert_contains "$out" "case(s), dearest: alpha#" "and the dearest cases by figure: $out"
  assert_contains "$out" " — raise LOOP_SELFTEST_SET_MAX_SECONDS to run it" "with the one thing a caller can change: $out"
  assert_eq "" "$(cat "$d/ran" 2>/dev/null)" "no case's process group was started: $(cat "$d/ran" 2>/dev/null)"
  assert_eq "$d/tmp/case.*" "$(printf '%s\n' "$d"/tmp/case.*)" \
    "and no case's scratch tree was created: $(printf '%s\n' "$d"/tmp/case.*)"
  return 0
}

# A caller whose own ceiling covers the projection gets its run, and the line records the ceiling it accepted it for; a
# bound that is not a positive whole number is the default, and the suite says which reading it used.
case_driver_aCeilingThatCoversTheSetIsRecorded() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out rc
  d=$(scratch)
  out=$(driver_price_probe "$d" 1 alpha#one alpha#two) || fail "could not build the priced probe"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 >/dev/null 2>&1
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_SET_MAX_SECONDS=9000 LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1); rc=$?
  assert_eq "0" "$rc" "a ceiling that covers the projection runs the set: $out"
  assert_contains "$out" "set priced: 2 case(s) at 2 worker(s) — projection " "the projection is still stated: $out"
  assert_contains "$out" "(raised: 9000 s accepted)" "and the ceiling it accepted the projection for is recorded beside it: $out"

  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_SET_MAX_SECONDS=lots LOOP_SELFTEST_NPROC=8 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1); rc=$?
  assert_eq "0" "$rc" "a malformed bound is the default rather than a refused suite: $out"
  # The default is the gate's step bound, read from the profile this case hands the suite — so the figure is read here
  # too and not spelled: the bound moves when the measurement behind it moves (`cdd1cb0d` took it 1800 → 2400).
  expect_bound=$(sed -n 's/^LOOP_GATE_STEP_MAX_SECONDS=//p' "$LOOP_CONF" | tail -1)
  assert_contains "$out" "LOOP_SELFTEST_SET_MAX_SECONDS=lots is not a positive whole number — reading $expect_bound s (the gate's step bound)" \
    "and the suite says which bound it read instead: $out"
  return 0
}

# A host without space is not a case's failure (issue #1154), and neither half is observed on the reader it is built
# from: each is one run of a copied suite, so the contract the item names — the refusal before the first case, the
# counted-apart summary and the status — is what the case reads.
case_driver_aRootUnderTheRecordedFloorIsRefused() {
  # files: tools/loop/ tools/loop/tests/loop-selftest.sh
  local d nested conf high low zero unreadable blocker out rc
  d=$(scratch)
  out=$(nested_suite "$d" <<< "$STUB_SELECTION_CASES") || fail "could not build the nested suite"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)

  # The floor is the profile's key, so a run is put under one by copying the configuration and changing the number: a
  # floor above anything this host reports is a host that cannot hold the set, and one it is inside is a host it can.
  high="$d/high.conf"; low="$d/low.conf"; zero="$d/zero.conf"
  sed 's|^LOOP_SELFTEST_DISK_FLOOR_KB=.*|LOOP_SELFTEST_DISK_FLOOR_KB=999999999|' "$conf" > "$high" \
    || fail "could not write the configuration a floor above this host needs"
  sed 's|^LOOP_SELFTEST_DISK_FLOOR_KB=.*|LOOP_SELFTEST_DISK_FLOOR_KB=1|' "$conf" > "$low" \
    || fail "could not write the configuration a floor under this host needs"
  sed 's|^LOOP_SELFTEST_DISK_FLOOR_KB=.*|LOOP_SELFTEST_DISK_FLOOR_KB=0|' "$conf" > "$zero" \
    || fail "could not write the configuration with no floor"

  # Under the floor: the status a host that cannot be written in already leaves by, the figure, the path and the key
  # the line names — and no case's process group, which is what "before its first case" is about.
  : > "$d/ran"
  out=$(LOOP_CONF="$high" STUB_RUN_LOG="$d/ran" bash "$nested" --case 'stub#ownsGate' 2>&1); rc=$?
  assert_eq "2" "$rc" "a root under the recorded floor is refused before its first case: $out"
  assert_contains "$out" " KB free under $d/tmp is under LOOP_SELFTEST_DISK_FLOOR_KB=999999999" \
    "the refusal names the figure it read, the path it read it on and the key the floor came from: $out"
  assert_eq "" "$(cat "$d/ran" 2>/dev/null)" "and no case's process group was started: $(cat "$d/ran" 2>/dev/null)"

  # The same configuration with the number a host is inside: what decides is the reading, not the check's presence.
  out=$(LOOP_CONF="$low" STUB_RUN_LOG="$d/ran" bash "$nested" --case 'stub#ownsGate' 2>&1); rc=$?
  assert_eq "0" "$rc" "a root inside its floor runs: $out"
  assert_contains "$out" "PASS stub#ownsGate" "and the case the run selected is the one that passed: $out"
  assert_eq "stub#ownsGate" "$(cat "$d/ran" 2>/dev/null)" "and it is the only case that started: $(cat "$d/ran" 2>/dev/null)"

  # `0` is no floor (D16): the check is off and a run that recorded none goes ahead on the same root.
  out=$(LOOP_CONF="$zero" STUB_RUN_LOG="$d/ran" bash "$nested" --case 'stub#ownsGate' 2>&1); rc=$?
  assert_eq "0" "$rc" "a floor of zero refuses nothing: $out"
  assert_contains "$out" "PASS stub#ownsGate" "and the selected case ran: $out"

  # A reading that cannot be taken is no measurement either: a root under a file cannot be created, so `df` answers
  # nothing about it, and the run is refused with the line naming the reading rather than a figure.
  blocker="$d/blocker"; unreadable="$d/unreadable.conf"
  : > "$blocker"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$blocker/nested\"|" "$conf" > "$unreadable" \
    || fail "could not write the configuration an unreadable root needs"
  : > "$d/ran"
  out=$(LOOP_CONF="$unreadable" STUB_RUN_LOG="$d/ran" bash "$nested" --case 'stub#ownsGate' 2>&1); rc=$?
  assert_eq "2" "$rc" "a root whose free space cannot be read is refused by the same status: $out"
  assert_contains "$out" "the free space under $blocker/nested cannot be read" \
    "and the line names the reading it could not take: $out"
  assert_eq "" "$(cat "$d/ran" 2>/dev/null)" "and no case of it started either: $(cat "$d/ran" 2>/dev/null)"
  return 0
}

# The other half is a case's own text: the host's failure is named as the host's on the case's line and counted apart
# on the summary, and a run whose every failure was the host's leaves by the refusal's status rather than the change's.
case_driver_aCaseThatCouldNotWriteIsTheHostsFailure() {
  # files: tools/loop/ tools/loop/tests/loop-selftest.sh
  local d nested conf cases out rc
  d=$(scratch)
  cases="$d/write-error-cases.sh"
  cat > "$cases" <<'CASES'
LOOP_SHELL_CASES=('stub#couldNotWrite' 'stub#saidItInEnglish' 'stub#brokeOfItsOwn')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() { "case_${1%%#*}_${1#*#}"; }
case_stub_couldNotWrite() {
  # files: stub-write.txt
  printf 'printf: Schreibfehler: Der zugewiesene Plattenplatz (Quota) ist ueberschritten\n'
  exit 1
}
case_stub_saidItInEnglish() {
  # files: stub-write.txt
  printf 'printf: No space left on device\n'
  exit 1
}
case_stub_brokeOfItsOwn() {
  # files: stub-assert.txt
  printf 'asserted 1, got 2\n'
  exit 1
}
CASES
  out=$(nested_suite "$d" < "$cases") || fail "could not build the nested suite"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  printf 'the input of stub#couldNotWrite\n' > "$d/nested/stub-write.txt" || fail "could not write a declared input"
  printf 'the input of stub#brokeOfItsOwn\n' > "$d/nested/stub-assert.txt" || fail "could not write a declared input"

  # A run whose only failure is the host's measured nothing about the change: the case's line says which of the two
  # it is, the summary counts it apart, and the status is the refusal's (2) rather than the change's red (1).
  out=$(LOOP_CONF="$conf" bash "$nested" --case 'stub#couldNotWrite' 2>&1); rc=$?
  assert_eq "2" "$rc" "a run whose every failure is a write error leaves by 2, not by the change's red: $out"
  assert_contains "$out" "FAIL stub#couldNotWrite (environment: write error)" \
    "the case's own line names the host and not the change: $out"
  assert_contains "$out" "1 of 1 cases failed — 1 of them environment (write error), not this change" \
    "and the summary counts the host's failure apart from the change's: $out"

  # One failure the case itself broke keeps the red, and the environment is still named beside it: the count is of the
  # host's failures, not of the run's failures. The same failure is written two ways on this host (a libc's English,
  # a fixture's German), and both are the host's.
  out=$(LOOP_CONF="$conf" bash "$nested" --case 'stub#*' 2>&1); rc=$?
  assert_eq "1" "$rc" "a run with one failure of its own keeps the change's red status: $out"
  assert_contains "$out" "FAIL stub#saidItInEnglish (environment: write error)" \
    "and the English wording of the same failure is the host's too: $out"
  assert_contains "$out" "FAIL stub#brokeOfItsOwn" "the case that failed on its own keeps the line it had: $out"
  assert_contains "$out" "3 of 3 cases failed" "and the summary counts all three: $out"
  assert_contains "$out" "2 of them environment (write error), not this change" \
    "naming the host's half of them: $out"
  return 0
}
case_driver_theRefusalNamesThePoolItAssumed() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested conf out rc at2 at16
  d=$(scratch)
  out=$(driver_price_probe "$d" 2 alpha#one alpha#two alpha#three alpha#four alpha#five alpha#six alpha#seven alpha#eight) ||
    fail "could not build the priced probe"
  nested=$(printf '%s\n' "$out" | sed -n 1p)
  conf=$(printf '%s\n' "$out" | sed -n 2p)
  LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=16 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 8 >/dev/null 2>&1
  sed -i 's|^LOOP_SELFTEST_SET_MAX_SECONDS=.*|LOOP_SELFTEST_SET_MAX_SECONDS=4|' "$conf" || fail "could not lower the bound"
  out=$(LOOP_CONF="$conf" LOOP_SELFTEST_NPROC=16 LOOP_SELFTEST_LOAD1=0 bash "$nested" --jobs 2 2>&1); rc=$?
  assert_eq "2" "$rc" "eight two-second cases do not fit four seconds at two workers: $out"
  assert_contains "$out" " at 2 worker(s) over the 4 s bound " "the refusal names the pool its projection was computed at: $out"
  assert_contains "$out" "the same selection at 16 worker(s) is " "and the same selection at the host's CPU count: $out"
  at2=$(printf '%s\n' "$out" | sed -n 's/.*projection of \([0-9][0-9]*\.[0-9][0-9]\) s at 2 worker.*/\1/p')
  at16=$(printf '%s\n' "$out" | sed -n 's/.*at 16 worker(s) is \([0-9][0-9]*\.[0-9][0-9]\) s.*/\1/p')
  [ -n "$at2" ] && [ -n "$at16" ] || fail "both figures are printed, each beside its own pool: $out"
  assert_eq "fits" "$(awk -v a="$at16" 'BEGIN { print (a + 0) <= 4 ? "fits" : "over" }')" \
    "the figure at the host's CPU count fits the bound the caller's pool exceeds: $out"
  return 0
}
case_driver_everyScriptASelfTestRunsIsExecutable() {
  # files: tools/loop/tests/loop-mutations-selftest.sh tools/loop/tests/ tools/tests/
  core_ensure
  local selftest var path mode bad=""
  # A self-test that runs its subject as a program tests `[ -x "$var" ]` first, and a mode is a fact of the *index*, not
  # of a working copy: `tools/loop/tests/loop-mutations.sh` read 100755 at one commit and 100644 from the next, and every
  # gate step that ran its selftest was red on it for five landings — while a hand-run `bash …/loop-mutations.sh` stayed
  # green, because `bash <path>` needs no bit (issues #1149, #1133, #1134). Two items of the night of 2026-12-01 died on
  # exactly that step.
  #
  # The rule the selftests already state is read out of them: for every `[ -x "$var" ]` in a `*selftest.sh`, the path
  # `var` is assigned in the same file, and that path must carry 100755 in the index — so a clone, a worktree and a fresh
  # checkout all see what the test sees.
  for selftest in $(git -C "$LOOP_ROOT" ls-files 'tools/**/*selftest.sh' 'tools/*selftest.sh' 2>/dev/null); do
    for var in $(grep -oE '\[ -x "\$[a-z_]+" \]' "$LOOP_ROOT/$selftest" 2>/dev/null | sed -e 's/.*\$//' -e 's/" \]//' | sort -u); do
      [ -n "$var" ] || continue
      path=$(grep -E "^${var}=" "$LOOP_ROOT/$selftest" | head -1 | sed -e "s/^${var}=//" -e 's/^"//' -e 's/"$//' -e 's/^\$root\///')
      case "$path" in ''|*'$'*) continue ;; esac
      mode=$(git -C "$LOOP_ROOT" ls-files -s "$path" 2>/dev/null | awk '{print $1}')
      [ -n "$mode" ] || continue
      [ "$mode" = "100755" ] || bad="$bad $path($mode)"
    done
  done
  assert_eq "" "$bad" "every script a self-test runs as a program carries the exec bit in the index:$bad"
  return 0
}
case_driver_aScratchRootACaseMadeReadOnlyIsStillRemoved() {
  # files: tools/issues/ tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/
  local d nested tmp conf out
  d=$(scratch); nested="$d/nested"; tmp="$d/tmp"
  mkdir -p "$tmp"
  # A case that clears a mode on the directory it made leaves what `rm -rf` cannot empty: the shape measured in a
  # JUnit scratch on 2026-12-02, `.tmp/junit1/junit2/maps/berlin` at 0555 — the write bit is off, so every entry inside
  # answers `Keine Berechtigung` and the suite removes nothing. The shape recurs in every case that chmods a fixture,
  # so the suite's own teardown restores the write bit over its whole scratch root before it removes it, and the tree
  # a case made read-only goes the way a clean one goes (issue #1194).
  nested=$(nested_tree "$d")
  cat > "$nested/tools/loop/tests/loop-cases.sh" <<'CASES'
LOOP_SHELL_CASES=('stub#clearsAMode')
loop_shell_cases() { printf '%s\n' "${LOOP_SHELL_CASES[@]}"; }
loop_run_shell_case() {
  local tree
  tree=$(mktemp -d "$LOOP_CASE_TMP/case.XXXXXX")
  mkdir -p "$tree/maps/berlin"
  printf 'x\n' > "$tree/maps/berlin/map.lib"
  chmod 555 "$tree/maps/berlin"
}
CASES
  conf="$d/loop.conf"
  sed "s|^LOOP_TMP_DIR=.*|LOOP_TMP_DIR=\"$tmp\"|" "$LOOP_CONF" > "$conf" || fail "could not write the loop configuration"
  export LOOP_CONF="$conf"
  out=$(bash "$nested/tools/loop/tests/loop-selftest.sh" --case 'stub#clearsAMode' 2>&1)
  assert_eq "0" "$?" "a case that clears a mode is green, and its suite is too: $out"
  # The suite makes its own root *under* `$tmp`, so what proves the teardown worked is that nothing of it is left: a
  # scratch the suite could not empty stands there with the read-only tree inside it.
  [ -z "$(ls -A "$tmp" 2>/dev/null)" ] ||
    fail "the suite removed nothing of its scratch root, and named nothing: $(ls -A "$tmp" | tr '\n' ' ')"
}
case_driver_theDeliveryArmIsItsOwnersBody() {
  # files: tools/loop/run.sh tools/loop/worktree-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The delivery arm (#1160) commits the tree a bound-ended child left when the gate run on that tree passed. Its body
  # was the entry's own text until #1286; it is `worktree-arm.sh`'s now, which is the file the `commit` rows of
  # `phases.tsv` and the `worktree` rows of `layout.tsv` name for this phase's own work.
  arm="$LOOP_ENGINE/worktree-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^delivery_commit\(\)' "$arm")" \
    "the delivery arm is a function of the file its phase's row names"
  assert_eq "1" "$(grep -c -x '        delivery_commit "$issue" "$slug"' "$entry")" \
    "the entry enters it through one call"
  # The `progress commit` site stays in the entry: the phase table is one row per line the entry prints, and a body
  # that printed its own phase would leave that row with no site at all.
  body=$(sed -n '/^delivery_commit()/,/^}/p' "$arm")
  case "$body" in
    *progress*) fail "the arm prints the phase the entry's table names: $body" ;;
  esac
  assert_contains "$body" 'end-item' "the arm performs the commit the item delivery needs"
  assert_contains "$body" 'archive' "and reads the change back off the archive it just committed"
  assert_contains "$(awk -F'\t' '$1 == "worktree-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "delivery_commit" \
    "the layout row owns the name"
  assert_eq "worktree-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "delivery_commit" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
  assert_eq "1" "$(grep -c 'progress commit "end-item taken for a bound-ended child' "$entry")" \
    "the entry still prints the phase's own site"
}
case_driver_theEvidenceReadingIsItsOwnersBody() {
  # files: tools/loop/run.sh tools/loop/evidence.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The three facts the closure rests on — whether the item cited anything, which directory its archived change carries,
  # and whether that directory holds an entry — stood in the entry until #1287. `evidence.sh` owns them now: it is the
  # file `layout.tsv` names for the evidence subject, and the reading is one call.
  arm="$LOOP_ENGINE/evidence.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^evidence_reading\(\)' "$arm")" \
    "the evidence reading is a function of the file its subject's row names"
  assert_eq "1" "$(grep -c -E '^  evidence_reading "' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^evidence_reading()/,/^}/p' "$arm")
  for fact in cited_evidence change_evidence carried; do
    assert_contains "$body" "$fact" "the arm assigns $fact"
    assert_eq "0" "$(grep -c -E "^  ${fact}=" "$entry")" "and the entry does not compute it again"
  done
  assert_contains "$body" 'openspec/changes/archive' "the directory it names is the archived change's own"
  assert_contains "$(awk -F'\t' '$1 == "evidence.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "evidence_reading" \
    "the layout row owns the name"
  assert_eq "evidence.sh run.sh" \
    "$(awk -F'\t' '$1 == "evidence_reading" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}
case_driver_theGateFieldIsItsOwnersBody() {
  # files: tools/loop/run.sh tools/loop/gate-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv tools/loop/phases.tsv
  local arm entry read_at field_at site_at owned
  # The item's gate field — the tally this item's gate wrote and the three shapes the record carries — was the entry's
  # arithmetic until #1285. It is `gate-arm.sh`'s now, which is the file `phases.tsv` names for the `gate` row's own
  # work: `gate.sh` is the gate child itself and runs its own body, so its functions are not callable from the run.
  arm="$LOOP_ENGINE/gate-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^gate_tally_read\(\)' "$arm")" "the tally reading is the arm's function"
  assert_eq "1" "$(grep -c -E '^gate_field_of\(\)' "$arm")" "and so is the field it composes"
  read_at=$(grep -n -E '^  gate_tally_read "' "$entry" | cut -d: -f1)
  site_at=$(grep -n -E '^  progress gate "read — ' "$entry" | cut -d: -f1)
  field_at=$(grep -n -E '^  gate_field_of "' "$entry" | cut -d: -f1)
  assert_eq "1" "$(printf '%s\n' "$read_at" | grep -c .)" "the entry enters the reading through one call"
  assert_eq "1" "$(printf '%s\n' "$site_at" | grep -c .)" "and keeps the `progress gate` site the table is read against"
  assert_eq "1" "$(printf '%s\n' "$field_at" | grep -c .)" "and composes the field through one call"
  # The site stands *between* them: the reading produces `$gate_found`, the site prints it, and the field is composed
  # from it — a body that printed its own phase would have to run after the reading and before the field, which is the
  # one order the table's row cannot express.
  [ "$read_at" -lt "$site_at" ] && [ "$site_at" -lt "$field_at" ] ||
    fail "the site does not stand between the reading and the field: $read_at $site_at $field_at"
  for fact in gate_tally gate_xmls gate_found gate_field; do
    assert_eq "0" "$(grep -c -E "^  ${fact}=" "$entry")" "the entry does not compute $fact itself"
  done
  owned=$(awk -F'\t' '$1 == "gate-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")
  assert_contains "$owned" "gate_tally_read" "the layout row owns the reading"
  assert_contains "$owned" "gate_field_of" "and the field"
  assert_eq "gate-arm.sh" "$(awk -F'\t' '$1 == "gate" && $6 == 10 { print $2 }' "$LOOP_ENGINE/phases.tsv")" \
    "the phase row names the arm as the owner of the site's own work"
  assert_eq "gate-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "gate_field_of" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}
case_driver_theRedTallyRefusalIsTheGateArmsBody() {
  # files: tools/loop/run.sh tools/loop/gate-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The silence over a red tally — the attribution of which tree failed the case, the refusal that blocks the item when
  # the close records no waiver, and the reverse side that drops a clause beside a green tally — was the entry's text
  # until #1188. `gate-arm.sh` owns the `gate` row of `phases.tsv`, so the decision is its function and the entry calls
  # it once.
  arm="$LOOP_ENGINE/gate-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^gate_red_refusal\(\)' "$arm")" \
    "the refusal is a function of the file the gate row names"
  assert_eq "1" "$(grep -c -E '^  gate_red_refusal "' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^gate_red_refusal()/,/^}/p' "$arm")
  assert_contains "$body" 'attribute_red_gate' "the arm takes the attribution before the refusal"
  assert_contains "$body" 'step_classify refused' "and blocks the item a red tally with no clause leaves"
  for value in gate_attribution attribution_args gate_waived gate_waived_suite; do
    assert_contains "$body" "$value" "the arm hands back $value"
  done
  # …and the two the entry used to *decide* are the arm's now: a waiver is read from the child's own report before the
  # call and travels in, which is why only the attribution and its arguments are asserted absent from the entry.
  for value in gate_attribution attribution_args; do
    assert_eq "0" "$(grep -c -E "^  ${value}=" "$entry")" "and the entry does not decide $value again"
  done
  assert_eq "0" "$(grep -c 'records no waiver' "$entry")" "the refusal's own sentence is not the entry's text"
  assert_contains "$(awk -F'\t' '$1 == "gate-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "gate_red_refusal" \
    "the layout row owns the name"
  assert_eq "gate-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "gate_red_refusal" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}
case_driver_theReviewRoundsChildIsItsOwnersBody() {
  # files: tools/loop/run.sh tools/loop/review-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The round's child — its prompt, the child, the retry a silent cut buys and the restart a bound-cut reading gets —
  # was the entry's own `while :; do … done` until #1292. `review-arm.sh` holds it now, and the entry reads the one flag
  # the rounds loop decides on: a round that answered nothing twice ends the rounds, not the item.
  arm="$LOOP_ENGINE/review-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^review_round_child\(\)' "$arm")" \
    "the round's child is a function of the phase's arm file"
  assert_eq "1" "$(grep -c -x '      review_round_child' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^review_round_child()/,/^}/p' "$arm")
  for part in render_reviewer_prompt run_child review-answer-cut-retry review_restart_note review_restart_scope; do
    assert_contains "$body" "$part" "the arm performs $part"
  done
  # The two edges the body had are the arm's own loop now, and the flag it leaves is the entry's one decision: a
  # `break` inside the function can only leave the function's loop, which is why the cut-twice exit has to be a value.
  assert_eq "1" "$(printf '%s\n' "$body" | grep -c -E '^    break$')" "the arm's loop keeps its one cut-twice exit"
  assert_eq "1" "$(printf '%s\n' "$body" | grep -c -E '^      continue$')" "and the restart's own continue"
  assert_eq "1" "$(grep -c 'if \[ "\$review_cut_twice" -eq 1 \]; then break; fi' "$entry")" \
    "the entry maps the flag onto the edge the body stood for"
  assert_eq "0" "$(grep -c -E '^      while :; do$' "$entry")" \
    "and no round loop is left in the entry"
  assert_contains "$(awk -F'\t' '$1 == "review-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "review_round_child" \
    "the layout row owns the name"
  assert_eq "review-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "review_round_child" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}
case_driver_theReviewPhaseHasARowAndASite() {
  # files: tools/loop/run.sh tools/loop/phases.tsv tools/loop/layout.tsv tools/loop/gate-arm.sh
  local row owner site_at order phase_lines pos
  # Every other arm a phase owns has a row and a site: the item phase's are its three `item` rows, the gate phase's is
  # the `gate` row. The review phase had neither until #1295 — the entry printed no `progress review` line, so the arm
  # #1292 lifted belonged to no declared phase and the table could not be read against the entry in either direction.
  row=$(awk -F'\t' '$1 == "review" { print $0 }' "$LOOP_ENGINE/phases.tsv")
  [ -n "$row" ] || fail "phases.tsv carries no review row: $(grep -vc '^#' "$LOOP_ENGINE/phases.tsv") row(s)"
  owner=$(printf '%s\n' "$row" | cut -f2)
  assert_eq "review-arm.sh" "$owner" "the row names the arm that performs the phase"
  assert_eq "review" "$(printf '%s\n' "$row" | cut -f5)" "and the status the site records is the phase's own word"
  order=$(printf '%s\n' "$row" | cut -f6)
  site_at=$(grep -n -E '^    progress review "' "$LOOP_ENGINE/run.sh" | cut -d: -f1)
  assert_eq "1" "$(printf '%s\n' "$site_at" | grep -c .)" "the entry prints the site the row names"
  # The order is the site's position among the entry's `progress` lines, counted from one with `note` excluded: the
  # review site stands last, after the gate and the delivery arm's commit.
  phase_lines=$(grep -E '^ *progress [a-z]' "$LOOP_ENGINE/run.sh" | grep -vc 'progress note')
  assert_eq "$phase_lines" \
    "$(awk -F'\t' '$0 !~ /^#/ && $1 != "" { if ($6 > n) n = $6 } END { print n }' "$LOOP_ENGINE/phases.tsv")" \
    "the last row's order is the number of phase lines the entry prints"
  pos=$(grep -E '^ *progress [a-z]' "$LOOP_ENGINE/run.sh" | grep -v 'progress note' | grep -n 'progress review' | cut -d: -f1)
  assert_eq "$(printf '%s\n' "$row" | cut -f6)" "$pos" "and the row's order is that site's position"
  assert_contains "$(awk -F'\t' '$1 == "run.sh" { print $6 }' "$LOOP_ENGINE/layout.tsv")" "review" \
    "the entry's row owns the kind it now prints"
}
case_driver_theReviewWriteGuardsAreTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/review-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The two guards that discard a round the reviewer wrote through were the entry's own text until #1296. Both exits
  # mean the same thing — leave the round's loop and let the entry read the verdict just written — which is why they
  # are one unit and the bound arms (#1297) are not: one of those skips a write.
  arm="$LOOP_ENGINE/review-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^review_write_guards\(\)' "$arm")" \
    "the write guards are a function of the phase's arm file"
  assert_eq "1" "$(grep -c -x '      review_write_guards' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^review_write_guards()/,/^}/p' "$arm")
  assert_contains "$body" 'read_only' "the arm reads the read-only guard"
  assert_contains "$body" 'outside_write_decides' "and the project's own tree"
  assert_contains "$body" 'step_classify reviewer-wrote' "and blocks a round the reviewer wrote through"
  assert_contains "$body" 'step_classify outside-write' "in both shapes it can take"
  # Every exit ends the round's loop and hands back `2`: the verdict handling stands *inside* that loop, so leaving
  # it is what skips the handling — a `return 0` would run it and rewrite the verdict the arm just wrote (measured
  # on #1297's own unit, which reads `review-refused` where a bound leaves `cut-short`).
  assert_eq "0" "$(printf '%s\n' "$body" | grep -c -E '^ *break$')" "no loop edge is left inside the arm"
  assert_eq "2" "$(printf '%s\n' "$body" | grep -c -E '^ *return 2$')" "both guard exits hand back the value 2"
  assert_eq "1" "$(printf '%s\n' "$body" | grep -c -E '^ *return 0$')" "and the fall-through returns to the entry"
  assert_contains "$(grep -A1 -x '      review_write_guards' "$entry")" 'case "$?" in 2) break ;; esac' \
    "and the entry breaks the rounds on it"
  assert_eq "0" "$(grep -c -E '^      if \[ "\$read_only" = "on" \]' "$entry")" \
    "and the entry no longer holds the guard itself"
  assert_contains "$(awk -F'\t' '$1 == "review-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" \
    "review_write_guards" "the layout row owns the name"
  assert_eq "review-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "review_write_guards" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}
case_driver_theReviewBoundArmsAndTheGreenCutAreTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/review-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The three bounds a round can end at, and the green cut #1140 that one of them hands forward, were the entry's own
  # text until #1297. They are one unit because the green cut's exit leaves *before* `outcome="cut"` is written, so the
  # arm and the delivery it feeds are one decision.
  arm="$LOOP_ENGINE/review-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^review_bound_arms\(\)' "$arm")" "the bounds are a function of the phase's arm file"
  assert_eq "1" "$(grep -c -x '      review_bound_arms' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^review_bound_arms()/,/^}/p' "$arm")
  for part in reviewer_deadline deadline_claim reviewer_timeout_line green_cut_note green_cut_blocking round_bound_key; do
    assert_contains "$body" "$part" "the arm decides $part"
  done
  # Every exit ends the round's loop: `2` is the value the entry breaks the rounds on, because the verdict handling
  # stands *inside* that loop and `break` skipped it. A `return 0` there would run the handling and rewrite the verdict
  # the arm had just written — measured on `run#aReviewerEndedAtItsTurnBoundIsNotARefusal`, which then read
  # `review-refused` where the bound leaves `cut-short`.
  assert_eq "0" "$(printf '%s\n' "$body" | grep -c -E '^ *break$')" "no loop edge is left inside the arm"
  assert_eq "3" "$(printf '%s\n' "$body" | grep -c -E '^ *return 2$')" "all three exits hand back the value 2"
  # Every arm that hands back 2 has its mapping: the write guards, these bounds, and the verdict (#1294).
  assert_eq "4" "$(grep -c -F 'case "$?" in 2) break ;; esac' "$entry")" \
    "and the entry breaks the rounds at each arm's site that hands back 2"
  assert_contains "$(awk -F'\t' '$1 == "review-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" \
    "review_bound_arms" "the layout row owns the name"
  assert_eq "review-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "review_bound_arms" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}
case_driver_theReviewVerdictIsTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/review-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # What a round's answer means — the blocking count over the `VERDICT:` word (#205), the two record writes on the
  # branch (#262, #975), the route comparison (#977) and the refusal that names no finding (#1085) — was the entry's
  # own text until #1294.
  arm="$LOOP_ENGINE/review-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^review_verdict_of\(\)' "$arm")" "the verdict is a function of the phase's arm file"
  assert_eq "1" "$(grep -c -x '      review_verdict_of' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^review_verdict_of()/,/^}/p' "$arm")
  for part in blocking_count report_verdict loop_route_divergence record-review-round record-review-failure \
    refusal_named_nothing; do
    assert_contains "$body" "$part" "the arm decides $part"
  done
  # The three exits (a pass, a notes-only answer, a refusal naming nothing) end the rounds; the fourth path returns 0
  # and the entry goes on to the rework the refusal buys.
  assert_eq "3" "$(printf '%s\n' "$body" | grep -c -E '^ *return 2$')" "the three exits hand back 2"
  assert_eq "1" "$(printf '%s\n' "$body" | grep -c -E '^ *return 0$')" "and the rework path returns to the entry"
  assert_eq "0" "$(grep -c -E '^      blocking=\$\(blocking_count' "$entry")" \
    "the entry no longer counts the round's blocking findings"
  assert_contains "$(grep -A1 -x '      review_verdict_of' "$entry")" 'case "$?" in 2) break ;; esac' \
    "and it breaks the rounds when the arm says they are over"
  assert_contains "$(awk -F'\t' '$1 == "review-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" \
    "review_verdict_of" "the layout row owns the name"
  assert_eq "review-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "review_verdict_of" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}

case_driver_theRoundsARefusalEarnsAreTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/review-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The two rounds a refusal can earn — the corrective round (#186, #187, #245) and the earned third round a finding
  # that moved buys (#1090) — stood in the entry's rounds loop until #1190. They are one unit because they decide the
  # same thing: whether the next round exists at all, and what it reads.
  arm="$LOOP_ENGINE/review-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^review_extra_rounds\(\)' "$arm")" "the extra rounds are a function of the arm file"
  assert_eq "1" "$(grep -c -x '      review_extra_rounds' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^review_extra_rounds()/,/^}/p' "$arm")
  for part in round1_findings corrections_only corrective_round_used earned_round_used round_findings_not_in \
    review_correction_scope; do
    assert_contains "$body" "$part" "the arm decides $part"
  done
  # One exit ends the rounds when neither round is earned, and it hands back 2 for the entry to break on — the verdict
  # handling and the rework stand inside that loop.
  assert_eq "1" "$(printf '%s\n' "$body" | grep -c -E '^ *return 2$')" "the round that earns nothing hands back 2"
  assert_eq "1" "$(printf '%s\n' "$body" | grep -c -E '^ *return 0$')" "and an earned round returns to the entry"
  assert_contains "$(grep -A1 -x '      review_extra_rounds' "$entry")" 'case "$?" in 2) break ;; esac' \
    "which breaks the rounds on it"
  assert_contains "$(awk -F'\t' '$1 == "review-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" \
    "review_extra_rounds" "the layout row owns the name"
  assert_eq "review-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "review_extra_rounds" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}

case_driver_theCloseMergeIsTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # A finished item is not closed until the fix is in the tree (#229): the branch the run committed on is merged onto the
  # base, and a merge the run cannot take blocks the item rather than closing it. That decision and the release of the
  # branch it consumes stood in the entry until #1299.
  arm="$LOOP_ENGINE/close-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^close_merge\(\)' "$arm")" "the merge is a function of the close arm"
  assert_eq "1" "$(grep -c -x '    close_merge "$issue" "fix/issue-$issue-$slug" "${pr_number:-}"' "$entry")" \
    "the entry enters it through one call, handing it the number the request was opened on (issue #1349)"
  body=$(sed -n '/^close_merge()/,/^}/p' "$arm")
  # The landing is the forge's (issue #1350): the arm asks it to merge the request, and the run no longer merges its
  # own branch into the base — a fallback would be the bypass the branch protection cannot see.
  assert_contains "$body" 'forge_merge_landing' "the arm has the forge land the request"
  assert_not_contains "$body" 'merge_committed_branch' "and no longer performs a merge of its own"
  assert_contains "$body" 'step_classify unmergeable' "and blocks an item the forge will not merge"
  assert_contains "$body" 'release-branch' "and releases the branch the landing consumed"
  assert_eq "0" "$(grep -c -E '^    merge_committed_branch ' "$entry")" "the entry no longer merges by hand"
  assert_eq "0" "$(grep -c -F 'release-branch "fix/issue-' "$entry")" "nor releases the branch itself"
  assert_contains "$(awk -F'\t' '$1 == "close-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" "close_merge" \
    "the layout row owns the name"
  assert_eq "close-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "close_merge" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}

case_driver_theClosureIsTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/close-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The closure a closed item leaves — the evidence it names, the reason it gives, the note the tracker carries, the
  # label projection and the state write — was the entry's own `case` arm until #1300.
  arm="$LOOP_ENGINE/close-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^close_write_closure\(\)' "$arm")" "the closure is a function of the close arm"
  assert_eq "1" "$(grep -c -x '      close_write_closure' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^close_write_closure()/,/^}/p' "$arm")
  for part in evidence_paths close_reason close_args loop_labels loop_state score_landings; do
    assert_contains "$body" "$part" "the arm performs $part"
  done
  # The prose the closure carries is the arm's now, and so are the two clauses it can add — a bound-ended round
  # (#1140) and a refusal that blocked nothing (#1085).
  assert_contains "$body" 'green_cut_note' "the bound-ended round is named in the closure"
  assert_contains "$body" 'review_notes_text' "and the notes a non-blocking refusal wrote"
  assert_eq "0" "$(grep -c -E '^      evidence_paths=' "$entry")" "the entry no longer composes the evidence list"
  assert_eq "0" "$(grep -c -E '^      loop_state done "\$issue" --result done' "$entry")" \
    "nor writes the closed state itself"
  assert_contains "$(awk -F'\t' '$1 == "close-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" \
    "close_write_closure" "the layout row owns the name"
  assert_eq "close-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "close_write_closure" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}

case_driver_theRunsReportIsTheArmsBody() {
  # files: tools/loop/run.sh tools/loop/report-arm.sh tools/loop/layout.tsv tools/loop/shared.tsv
  local arm entry body
  # The run's own record — the report a caller reads, the kept worktree and the sweep of the branches the base already
  # holds — was `end_run`, the entry's last function, until #1192.
  arm="$LOOP_ENGINE/report-arm.sh"; entry="$LOOP_ENGINE/run.sh"
  assert_eq "1" "$(grep -c -E '^run_report_arm\(\)' "$arm")" "the run's record is the report arm's function"
  assert_eq "1" "$(grep -c -x '  run_report_arm' "$entry")" "the entry enters it through one call"
  body=$(sed -n '/^run_report_arm()/,/^}/p' "$arm")
  for part in 'report.sh' 'prune-landed' 'worktree-kept'; do
    assert_contains "$body" "$part" "the arm performs $part"
  done
  # `end_run` keeps its name and its callers (`on_exit`, `on_signal`): it is the entry's one call into the arm, so a
  # reader who follows the trap still lands on a function of the entry.
  assert_contains "$(sed -n '/^end_run()/,/^}/p' "$entry")" 'run_report_arm' \
    "the entry's own end_run is the arm's call"
  # Four other sites in the entry call the report (the start's refusals, the lock, the dry run): what changed is
  # that `end_run` — the one a run that worked items ends through — is the arm's call now, not another site.
  assert_eq "1" "$(sed -n '/^end_run()/,/^}/p' "$entry" | grep -c 'run_report_arm')" \
    "and its own body is the call, with no report of its own"
  assert_eq "0" "$(sed -n '/^end_run()/,/^}/p' "$entry" | grep -c 'report.sh')" \
    "so the report is printed from the arm and nowhere in the entry's end"
  assert_contains "$(awk -F'\t' '$1 == "report-arm.sh" { print $5 }' "$LOOP_ENGINE/layout.tsv")" \
    "run_report_arm" "the layout row owns the name"
  assert_eq "report-arm.sh run.sh" \
    "$(awk -F'\t' '$1 == "run_report_arm" { print $2 " " $3 }' "$LOOP_ENGINE/shared.tsv")" \
    "and the declaration names the file that assigns it and the one that reads it"
}

case_driver_theBoundaryCaseDeclaresTheFilesItGuards() {
  # files: tools/loop/tests/loop-selftest.sh tools/loop/state-item.sh tools/loop/state-queue.sh tools/loop/state-run.sh
  local files f
  files=$(bash "$LOOP_PROJECT_ROOT/tools/loop/tests/loop-selftest.sh" --case-files 2>&1) \
    || fail "the suite could not print the declared file set: $files"
  files=$(printf '%s\n' "$files" | awk -F'\t' '$1 == "run#theStartNamesTheBoundaryThatOfferedIt" { print $2 }')
  [ -n "$files" ] || fail "the suite declares no case run#theStartNamesTheBoundaryThatOfferedIt"
  for f in tools/loop/state-item.sh tools/loop/state-queue.sh tools/loop/state-run.sh; do
    case " $files " in
      *" $f "*) ;;
      *) fail "the boundary case must declare $f, which its change grew: got $files" ;;
    esac
  done
}

case_driver_aCasesScratchRootIsTheSameWidthWhateverTheSlot() {
  # files: tools/loop/tests/loop-selftest.sh
  # The composed worker prompt carries the case's own scratch root ten times (`tools/loop/child.sh` renders
  # `CHANGE_ROOT`, `WORK_PACKAGE`, `EVIDENCE_DIR`, `SCRATCH_DIR` and `WORKER_REFERENCE` under it), so a slot
  # directory one character longer renders a prompt ten bytes larger: the guard that reads that render against
  # `LOOP_WORKER_PROMPT_MAX_BYTES` then reports where the work sits instead of how large the template is — the same
  # tree passed the guard at 29 002 B on a one-digit slot and failed it at 29 012 B on a two-digit one (issue #1115).
  # The slot's number is the one path segment the driver owns, so the driver names it in a fixed width.
  local dir slot
  dir=$(dirname "$LOOP_CASE_TMP")
  slot=$(basename "$dir")
  case "$slot" in
    [0-9][0-9][0-9]) : ;;
    *) fail "the case root names its slot '$slot', a name whose width moves with the pool slot: the composed prompt carries that path ten times, so a two-digit slot renders it 10 B larger than a one-digit one and the guard reads the pool instead of the template (issue #1115)" ;;
  esac
  assert_eq "$(printf '%03d' "$((10#$slot))")" "$slot" \
    "and the name is the slot's own number, zero-padded, which is what gives every slot a path of the same length"
}
case_driver_theLayoutTableIsRaisedByItsTool() {
  # files: tools/loop/ tools/loop/layout.tsv tools/gen-layout-table.sh
  # The table's bound column is a measurement, and every branch of this engine edits it by hand — measured 2026-12-23: seventeen
  # of eighteen conflicting requests met on this one file, and two of them shipped the table with `<<<<<<< HEAD` in it. The tool
  # computes the column, so the table is checked against the tool instead of against a reader's memory.
  local out status
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gen-layout-table.sh" --root "$LOOP_PROJECT_ROOT" --check 2>&1)
  status=$?
  assert_eq "0" "$status" "the table is raised by its own tool: $out"
  assert_contains "$out" "layout-table: ok" "and the tool says so in one line"
  # The tool raises and never lowers: a row with headroom is not a stale row, because the column is a ceiling.
  local d
  d=$(scratch)
  mkdir -p "$d/tools/loop"
  printf 'a\nb\nc\n' > "$d/tools/loop/a.sh"
  printf 'a.sh\t2\t-\t-\n' > "$d/tools/loop/layout.tsv"
  bash "$LOOP_PROJECT_ROOT/tools/gen-layout-table.sh" --root "$d" >/dev/null 2>&1
  assert_eq "a.sh	3	-	-" "$(cat "$d/tools/loop/layout.tsv")" "a file past its bound raises the row to its length"
  printf 'a.sh\t5\t-\t-\n' > "$d/tools/loop/layout.tsv"
  bash "$LOOP_PROJECT_ROOT/tools/gen-layout-table.sh" --root "$d" >/dev/null 2>&1
  assert_eq "a.sh	5	-	-" "$(cat "$d/tools/loop/layout.tsv")" "a file inside its bound keeps the headroom it was argued for"
  return 0
}


case_driver_everyEmittedFieldIsDeclared() {
  # files: tools/loop/
  # The vocabulary refuses a field its row does not declare, and the refusal is a line on the stream — so a call site
  # that carries one extra field records nothing at all, and nothing in the suite noticed. Measured 2026-12-31:
  # `child.sh` emitted `progress=` against a row declaring `phase` and `silent`, so every stall cut that day printed
  # `LOOP-EMIT-REFUSED` and left no record of what it had cut (issue #1844).
  #
  # The check reads the two declarations against each other rather than copying either: the call sites out of the
  # engine's own scripts, the fields out of `events.tsv`. A continued line is joined first, and a `$(…)` group is
  # removed before the fields are read, because a value's own `|` or `=` is not a field. Under-reading is the safe
  # direction here — a field this misses is unguarded, while a field it invents would refuse a correct call site.
  local out
  out=$(awk '
    FNR == 1 { file = FILENAME }
    { buf = buf $0; if ($0 ~ /\\$/) { sub(/\\$/, "", buf); next } lines[++n] = buf; buf = "" }
    END {
      for (i = 1; i <= n; i++) {
        s = lines[i]
        sub(/^[ \t]+/, "", s)
        if (s !~ /loop_emit[ \t]/) continue
        sub(/.*loop_emit[ \t]+/, "", s)
        split(s, w, /[ \t]+/)
        kind = w[1]
        body = s
        for (k = 0; k < 6; k++) gsub(/\$\([^()]*\)/, "", body)
        split(body, t, /[ \t]+/)
        for (j = 2; j <= length(t); j++) {
          tok = t[j]
          if (tok == ";" || tok == "|" || tok == "&&" || tok == "||") break
          if (tok !~ /^[a-z_][a-z0-9_]*=/) continue
          nm = tok; sub(/=.*/, "", nm)
          print kind "\t" nm
        }
      }
    }
  ' "$LOOP_ENGINE"/*.sh | sort -u)
  [ -n "$out" ] || fail "no emit site was read at all, so this case proves nothing"

  local kind field declared bad=""
  while IFS="$(printf '\t')" read -r kind field; do
    declared=$(awk -F'\t' -v k="$kind" '$0 !~ /^#/ && $1 == k { print $2; exit }' "$LOOP_ENGINE/events.tsv")
    if [ -z "$declared" ]; then
      bad="$bad $kind(no row)"; continue
    fi
    case "+$declared+" in
      *"+$field:"*) ;;
      *) bad="$bad $kind.$field" ;;
    esac
  done <<< "$out"
  [ -z "$bad" ] || fail "these fields are emitted and their row does not declare them:$bad"
  return 0
}
