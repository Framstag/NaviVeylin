#!/usr/bin/env bash
# The cases of group `gate`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
#
# A fixture case measures the *selection* of the gate it drives, over a throwaway repository that holds none of this
# tree's scripts. The profile's `LOOP_GATE_FIRST_STEPS` is a copy of this tree's, and its `*` pair names the census,
# which is owed by every path and so runs in every fixture tree too — where it would be red on the script's absence
# and not on what the case measures. The census's own selection is measured by
# `gate#aPathNoGlobNamesIsRedNotGreen`, against this tree's profile and this tree's script.
fixture_conf() { # <dest> — this profile, with the steps that reach outside a throwaway tree named empty
  cp "$LOOP_CONF" "$1" || fail "could not copy the loop configuration"
  printf 'LOOP_GATE_FIRST_STEPS=\n' >> "$1"
}

loop_shell_cases() {
  printf '%s\n' 'gate#theDeltaSelectsTheSuitesItTouches'
  printf '%s\n' 'gate#theMapCoversEveryPipelineStep'
  printf '%s\n' 'gate#theCompiledStepPackagesWhatThePipelinePackages'
  printf '%s\n' 'gate#aPipelineCheckIsOwedByItsPaths'
  printf '%s\n' 'gate#aPathACheckReadsOwesThatStepsCommandSet'
  printf '%s\n' 'gate#anEnginePathOwesTheRecordCheck'
  printf '%s\n' 'gate#theSuitesOutputReachesTheConsoleWhileItRuns'
  printf '%s\n' 'gate#aStepEndsWithItsCommandNotWithItsWatchers'
  printf '%s\n' 'gate#aStepCannotReadTheCallersStdin'
  printf '%s\n' 'gate#aStepIsBoundedAndTheOverrunNamesIt'
  printf '%s\n' 'gate#aStoppedStepIsNamedBeforeItsBound'
  printf '%s\n' 'gate#aPathNoGlobNamesIsRedNotGreen'
  printf '%s\n' 'gate#aFailingSuiteIsReadFromTheSameStream'
  printf '%s\n' 'gate#aFailingSuiteWithNoSummaryInventsNoTest'
  printf '%s\n' 'gate#aCompiledStepsTallyIsNotHidden'
  printf '%s\n' 'gate#aTestFailureIsAFailureNotAnError'
  printf '%s\n' 'gate#aLoneAssertionErrorIsNotACase'
  printf '%s\n' 'gate#aRedGateWritesTheLogItIsAttributedFrom'
  printf '%s\n' 'gate#theSummaryNamesWhatEachSuiteCost'
  printf '%s\n' 'gate#independentStepsRunTogether'
  printf '%s\n' 'gate#aFailingSuitesTallyIsUnchangedByItsNeighbours'
  printf '%s\n' 'gate#aBaseRedStepIsSubtractedAndNamed'
  printf '%s\n' 'gate#aStepsUnnamedRedIsPairedByItsLine'
  printf '%s\n' 'gate#theBaseStateIsMeasuredWhenTheGateFirstNeedsIt'
  printf '%s\n' 'gate#aStepIsNotHandedTheItemsSession'
  printf '%s\n' 'gate#aPooledWavePrintsEachStepWholeWhenItEnds'
  printf '%s\n' 'gate#aCarrierAnotherRunWroteIsNotReadAsThisOnes'
  printf '%s\n' 'gate#aSecondGateRefusesWhileOneRuns'
  printf '%s\n' 'gate#anArchivedArtefactOwesNoBuild'
  printf '%s\n' 'gate#aModuleResourceOwesTheBuild'
  printf '%s\n' 'gate#theGateNamesTheProfileItRead'
  printf '%s\n' 'gate#theChildReadsTheProfileOfTheTreeItWorksIn'
  printf '%s\n' 'gate#aThirdFullRunInOneSessionIsRefused'
  printf '%s\n' 'gate#theGateAndTheRoundNameOneTree'
  printf '%s\n' 'gate#aMovedChangeNamesTheSameTree'
  printf '%s\n' 'gate#aRedGateRestoresTheChangeToItsUnarchivedName'
  printf '%s\n' 'gate#theGateCompletesTheChangeBeforeTheGate'
  printf '%s\n' 'gate#runsUnderTheWorktreeEnvironment'
  printf '%s\n' 'gate#theDeltaHandsASuiteTheBaseItMeasured'
  printf '%s\n' 'gate#theBaseIsReadFromTheRunNotFromTheRemote'
  printf '%s\n' 'gate#theDeclarationCaseIsOwedFirst'
  printf '%s\n' 'gate#aGreenLogNamesNoFailingCase'
  printf '%s\n' 'gate#aFailingCaseCarriesItsFactsAndItsRerun'
  printf '%s\n' 'gate#twoFailuresNameTheFirstAndCountTheRest'
  printf '%s\n' 'gate#aStepThatNamesNoCaseIsAttributedByItsStep'
  printf '%s\n' 'gate#theBlockStaysInsideTheRecordedBound'
  printf '%s\n' 'gate#theStepBoundIsClampedByTheCeilingTheCallerNamed'
  printf '%s\n' 'gate#aGateEndedAtItsBoundEndsTheStepGroups'
  printf '%s\n' 'gate#aBaseThatMovedDuringTheGateIsStillMeasured'
  printf '%s\n' 'gate#aBaseRedMeasurementIsNotPaidTwice'
  printf '%s\n' 'gate#aGateKilledDuringItsBaseRedMeasurementEndsTheMeasurement'
  printf '%s\n' 'gate#aCompiledPathAsksTheCommandItsTreeOwns'
  printf '%s\n' 'gate#theBaseRedOwesEveryCompiledCommand'
  printf '%s\n' 'gate#aStructuralCheckMeasuresTheMergeWithTheMovedBase'
  printf '%s\n' 'gate#theAllowlistHidesNoRootResidue'
}

case_gate_theDeltaSelectsTheSuitesItTouches() {
  # files: tools/loop/gate.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf plan base
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt *.cpp"\n'
    printf 'LOOP_GATE_SUITES="notes/*|notes-check;tools/*|tools-check"\n'
  } >> "$conf"

  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "notes-check" "a note runs the check that reads notes: $plan"
  assert_not_contains "$plan" "compiled-gate" "and asks nothing of the build"

  printf 'fun main() {}\n' > "$p/Main.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a compiled change' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "compiled-gate" "a compiled path runs the build's gate: $plan"

  # …and a delta the profile gates nothing for says so, instead of reporting an empty gate as a pass.
  base=$(git -C "$p" rev-parse HEAD)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$plan" "nothing owed" "a delta no pattern covers owes nothing: $plan"
}
case_gate_theMapCoversEveryPipelineStep() {
  # files: tools/loop/loop.conf .github/workflows/build.yml
  local conf pipeline cmds map missing strip
  conf="$LOOP_ENGINE/loop.conf"
  # The key is recorded even when it is empty, like `LOOP_GATE_CMD`: a profile that names no pipeline has to say
  # so, or "the map is a copy with no alarm" is a state nobody reading the file can see.
  grep -q '^LOOP_GATE_PIPELINE=' "$conf" \
    || fail "the profile records no LOOP_GATE_PIPELINE, so the map is pinned to nothing and nobody can tell"
  pipeline=$(sed -n 's/^LOOP_GATE_PIPELINE="\(.*\)"/\1/p' "$conf")
  if [ -z "$pipeline" ]; then
    # A project with no pipeline (or one that chose not to pin its map) has nothing to compare against.
    return 0
  fi
  [ -f "$LOOP_PROJECT_ROOT/$pipeline" ] || fail "the profile pins the map to $pipeline, which the project does not carry"
  # The commands a check step runs: a step named `Check …` is a check (a publish step writes the tree and is not
  # one), and its commands are the `bash <path> …` lines it runs — inline after `run:` or one per line inside a
  # `run: |` block. A trailing `|| { … }` is the workflow's own error handling, not part of the command.
  #
  # The map names the command the pipeline runs, and the pipeline varies parts of it *at run time*: a leg narrows the
  # run with `--group <selection>`, and the step is handed the delta it owes as `${{ steps.delta.outputs.args }}`,
  # which carries `--from-git <base>`. A substitution the pipeline makes is not part of the command the map names,
  # and neither is the gate's own `--from-git {base}` narrowing on the map's side, so both sides are compared on
  # what they have in common. A leg runs *fewer* of the cases the map's driver entry runs — the map's entry is the
  # broader claim — so a leg answers to that entry and needs no pair of its own (issue #781, issue #779).
  # The strip below and the four parts of the command it removes are named here once: re-stating them beside the
  # helper is how a second copy of a rule drifts from the first.
  # strip() removes the parts the pipeline varies at run time, and they are four: the delta it is handed
  # (`${{ … }}` → `--from-git <base>`), the group a leg narrows with (`--group <selection>`), the share a leg cuts for
  # itself (`--shard <i/n>`, issue #1438), and the shell expansion that name carries (`$SHARD_ARGS`). The last three
  # are *selections* — they name fewer of the cases the map's driver entry runs, never a different command — and the two
  # readings added beside them (`--print-pool`, `--times`) change what the leg prints and not what it runs, which is the
  # same kind of variation: the map is the broader claim and a leg answers to it (issues #781, #779).
  #
  # What this cannot prove: a bare `$NAME` expansion is dropped too, so a step that passed its *script* as a variable
  # would be compared to the map on nothing. Every step here names its script literally, and a shape that did not would
  # be read as satisfied — the case's own limit rather than a passing check.
  strip() { sed -e 's/ \${{[^}]*}}//g' -e 's/ \${[^}]*}//g' -e 's/ \$[A-Za-z_][A-Za-z0-9_]*//g' -e 's/ --group [^ ]*//g' -e 's/ --from-git [^ ]*//g' -e 's/ --shard [^ ]*//g' -e 's/ --print-pool//g' -e 's/ --times//g' -e 's/  */ /g' -e 's/ $//'; }
  cmds_raw=$(awk '
    /^[[:space:]]*- name:/ { name=$0; sub(/^[[:space:]]*- name:[[:space:]]*/, "", name); incheck=(name ~ /^Check /); next }
    incheck {
      line=$0
      if (line ~ /^[[:space:]]*run:[[:space:]]*(bash|sh)[[:space:]]/) {
        sub(/^[[:space:]]*run:[[:space:]]*/, "", line); print line
      } else if (line ~ /^[[:space:]]*(bash|sh)[[:space:]]/) {
        sub(/^[[:space:]]*/, "", line); sub(/[[:space:]]*[|&;].*$/, "", line); print line
      }
    }' "$LOOP_PROJECT_ROOT/$pipeline" \
    | sed -e 's/^bash //' -e 's/^sh //' -e '/^$/d')
  cmds=$(printf '%s\n' "$cmds_raw" | strip | sort -u)
  [ -n "$cmds" ] || fail "the pipeline at $pipeline names no shell gate command: the pin would pass over nothing"
  map=$(sed -n 's/^LOOP_GATE_SUITES="\(.*\)"/\1/p' "$conf" | tr ';' '\n' \
    | sed -e 's/^[^|]*|//' -e 's/^bash //' -e 's/^sh //' -e '/^$/d' | strip | sort -u)
  [ -n "$map" ] || fail "the profile's suite map is empty"
  missing=$(comm -13 <(printf '%s\n' "$map") <(printf '%s\n' "$cmds"))
  [ -z "$missing" ] || fail "the suite map carries none of these commands the pipeline's Check steps run: $(printf '%s' "$missing" | tr '\n' ' ')"
  # …and no Check step hands the suite a flag that only *answers a question*: `--list`, `--print-pool`,
  # `--print-bound` and `--case-files` each print and leave, so a step that named one beside a run would replace the
  # run with that answer and read green having started no case at all. Measured 2026-12-17 on this job's first shape:
  # `--print-pool` sat beside `--group`/`--shard`, five legs finished in 16–22 s apiece, every one green, and not one
  # case had run — the vacuity the suite refuses for a selection it can see, arriving through a flag it could not.
  # The two spellings a step may use are checked, because the pipeline may pass them literally or through a variable.
  query='--list --print-pool --print-bound --case-files'
  flagged=$(printf '%s\n' "$cmds_raw" | grep -F 'loop-selftest.sh' | grep -oE -- '--[a-z-]+' | sort -u | grep -Fxf <(printf '%s\n' $query) || true)
  [ -z "$flagged" ] || fail "a pipeline Check step names the suite with $(printf '%s' "$flagged" | tr '\n' ' '), which prints its answer and exits — the step would run no case and read green (the run's own pool line is a step of its own)"
}
# The map's other half is the build. The pin above reads a `Check …` step's `bash`/`sh` line, and the pipeline's
# *build* step is a Gradle task, so it saw none of it: `LOOP_GATE_COMPILED_CMD` was a test invocation, and
# `-PjvmTestsOnly` prunes the artefact path on purpose, so a delta that broke Android compilation was green in the
# run and red on `main` (issue #1181). The profile therefore names the pipeline's packaging invocation in a row of
# its own, and this case is the pin on that row: the tasks the pipeline packages are the tasks the gate packages, and
# the two invocations stay two because the build refuses them in one.
case_gate_theCompiledStepPackagesWhatThePipelinePackages() {
  # files: tools/loop/loop.conf tools/loop/gate.sh .github/workflows/build.yml
  local d p conf pipeline base plan pkg_cmd tasks task
  conf="$LOOP_ENGINE/loop.conf"
  pipeline=$(sed -n 's/^LOOP_GATE_PIPELINE="\(.*\)"/\1/p' "$conf")
  # A profile that pins no pipeline has nothing for this row to answer to (the pin above says the same).
  [ -n "$pipeline" ] || return 0
  [ -f "$LOOP_PROJECT_ROOT/$pipeline" ] || fail "the profile pins the map to $pipeline, which the project does not carry"
  tasks=$(grep -o ':app:assemble[A-Za-z]*' "$LOOP_PROJECT_ROOT/$pipeline" | sort -u)
  [ -n "$tasks" ] || fail "the pipeline at $pipeline packages nothing, so this pin would pass over nothing"
  pkg_cmd=$(sed -n 's/^LOOP_GATE_PACKAGE_CMD="\(.*\)"/\1/p' "$conf")
  [ -n "$pkg_cmd" ] || fail "the profile names no LOOP_GATE_PACKAGE_CMD, so its compiled step is a test invocation alone and the pipeline's build step is owed by nothing: $tasks"
  for task in $tasks; do
    case "$pkg_cmd" in
      *"$task"*) ;;
      *) fail "the profile's packaging row does not run $task, which the pipeline's build step packages: $pkg_cmd" ;;
    esac
  done
  case "$pkg_cmd" in
    *-PjvmTestsOnly*) fail "-PjvmTestsOnly is refused beside a packaging task (app/build.gradle.kts), so the test suite and the packaging are two invocations: $pkg_cmd" ;;
  esac
  # The row is not a comment: a path the compiled patterns make compiled owes the packaging too, and the gate runs a
  # `compiled` step alone, so the packaging follows the build and precedes every suite.
  d=$(scratch); p=$(new_project)
  mkdir -p "$p/app/src"
  printf 'fun main() {}\n' > "$p/app/src/Main.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a compiled path' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "$pkg_cmd" "the plan for a compiled path owes the packaging invocation: $plan"
}
case_gate_aPipelineCheckIsOwedByItsPaths() {
  # files: tools/loop/loop.conf tools/loop/gate.sh tools/build-inputs.sh tools/tests/build-inputs-selftest.sh tools/tests/build-inputs-mutations.sh tools/check-portability.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base plan
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  mkdir -p "$p/tools"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$p/tools/build-inputs.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the build inputs' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  # Every command the step runs, not the two that happen to be first in the map: the pipeline runs the step as a
  # unit, and any of its commands can be the one that reddens (issue #242, review round 1).
  assert_contains "$plan" "tools/build-inputs.sh --check" "the check the pipeline runs over that path is owed: $plan"
  assert_contains "$plan" "tools/tests/build-inputs-selftest.sh" "and the suite that proves it: $plan"
  assert_contains "$plan" "tools/tests/build-inputs-mutations.sh --list" "and the mutation set the same step runs: $plan"
  # …and nothing from another step: a glob as coarse as `tools/*` would satisfy the three assertions above while
  # making the map claim every step for every path, which is the decision's rejected option 2.
  assert_not_contains "$plan" "tools/check-portability.sh" "and names no command of another step: $plan"
  return 0
}
case_gate_aPathACheckReadsOwesThatStepsCommandSet() {
  # files: tools/loop/ tools/loop/loop.conf tools/loop/gate.sh tools/loop/worktree.sh tools/loop/tests/loop-selftest.sh tools/issues/ tools/issues/create.sh tools/issues/check-metadata.sh tools/check-portability.sh tools/tests/check-portability-selftest.sh tools/tests/mutate-selftest.sh tools/mutate.sh tools/tests/portability-mutations.json tools/issues/tests/issue-tooling-selftest.sh tools/issues/tests/status-mutations.json tools/sensors/ tools/sensors/sensors.json tools/build-inputs.sh tools/tests/build-inputs-selftest.sh tools/tests/build-inputs-mutations.sh tools/tooling.json tools/pi-child-events.sh tools/case-harnesses.json tools/check-case-names.sh tools/tests/check-case-names-selftest.sh tools/tests/check-case-names-mutations.json
  local d p conf base plan
  d=$(scratch); p=$(new_project)
  conf="$LOOP_ENGINE/loop.conf"

  # 1. The loop's configuration, which `Check portability` opens: the whole portability step is owed.
  mkdir -p "$p/tools/loop"
  printf 'LOOP_GATE_CMD="tools/nope.sh"\n' > "$p/tools/loop/loop.conf"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the loop configuration' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "the check that reads the loop configuration is owed: $plan"
  assert_contains "$plan" "tools/tests/check-portability-selftest.sh" "and the suite that proves it: $plan"
  assert_contains "$plan" "tools/tests/mutate-selftest.sh" "and the runner's own guards: $plan"
  assert_contains "$plan" "tools/mutate.sh --mutations tools/tests/portability-mutations.json --list" \
    "and the mutation set the same step runs: $plan"
  # …and the path still carries the commands of the tool it names.
  assert_contains "$plan" "tools/loop/tests/loop-selftest.sh" "the loop's own suite is still owed: $plan"

  # 2. `tools/tooling.json`, read by `Check portability` and by `Check issue metadata`: both steps are owed.
  printf '{"repo": "a/b"}\n' > "$p/tools/tooling.json"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the profile' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "the portability check a config owes: $plan"
  assert_contains "$plan" "tools/tests/check-portability-selftest.sh" "and its suite: $plan"
  assert_contains "$plan" "tools/issues/check-metadata.sh" "and the issue-metadata step that reads it too: $plan"

  # 3. `tools/sensors/sensors.json`, read by all three of `Check portability`, `Check the build inputs` and
  #    `Check issue metadata`.
  mkdir -p "$p/tools/sensors"
  printf '{}\n' > "$p/tools/sensors/sensors.json"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the registry' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "the portability check the registry owes: $plan"
  assert_contains "$plan" "tools/build-inputs.sh --check" "and the build-inputs step that reads it: $plan"
  assert_contains "$plan" "tools/issues/check-metadata.sh" "and the issue-metadata step that reads it: $plan"

  # 4. An engine another step's case scans is a reader edge too: `lib#onlyTheSeamCallsTheRealCli` greps
  #    `tools/loop/*.sh` and `tools/sensors/*.sh`, so a delta touching one owes every command of
  #    `Check issue tooling` — and `tools/loop/worktree.sh` is an engine `Check portability` scans as well.
  printf '#!/usr/bin/env bash\nexit 0\n' > "$p/tools/loop/worktree.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine both checks scan' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "an engine the portability check scans owes that check: $plan"
  assert_contains "$plan" "tools/issues/tests/issue-tooling-selftest.sh" "and the issue-tooling step whose case greps it: $plan"
  assert_contains "$plan" "tools/mutate.sh --mutations tools/issues/tests/status-mutations.json --list" \
    "and every command of that step, its mutation sets included: $plan"

  # 5. `tools/issues/*.sh` is in `Check portability`'s engine set as well — the file the pipeline's own
  #    `portability#plantedSubmodulePathFails` case plants a leak into — so an engine there owes that check.
  mkdir -p "$p/tools/issues"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$p/tools/issues/create.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine the portability check scans' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-portability.sh" "an engine in the portability check's set owes it: $plan"
  assert_contains "$plan" "tools/tests/check-portability-selftest.sh" "and its suite: $plan"

  # 6. `tools/case-harnesses.json`, the registry the case-name checker reads (issue #1000). That checker is
  #    deliberately *not* owed by a spec-wide path — it is not in the loop's gate, because a spec-wide invariant
  #    must not redden one item's gate. Its own definition and this registry are the two narrow reader edges the map
  #    does carry: a delta that edits the checker's grammar is the delta whose cases must run.
  printf '{"rows": []}\n' > "$p/tools/case-harnesses.json"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the case registry' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/check-case-names.sh" "the registry owes the check that reads it: $plan"
  assert_contains "$plan" "tools/tests/check-case-names-selftest.sh" "and the suite that proves it: $plan"
  # …and the narrowness is the point: a delta that touches a shipped spec must not owe that step, which is the
  # reason the check is not in the loop's gate at all (its own header, issue #1000).
  mkdir -p "$p/openspec/specs/agent-issue-loop"
  printf '# a spec\n' > "$p/openspec/specs/agent-issue-loop/spec.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a shipped spec' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_not_contains "$plan" "tools/check-case-names.sh" \
    "a spec delta owes the spec checks that read it and not the case-name step: $plan"

  # 7. A cases file **beside** the one the suite reads today (issue #1104). The first-step row is keyed on the exact
  #    path, so a delta that writes a `# files:` declaration into a sibling cases file owed no first step and was
  #    refused only by the whole suite minutes in — the cost the row was added to remove (issue #792).
  mkdir -p "$p/tools/loop/tests/cases"
  printf '#!/usr/bin/env bash\n# a cases file beside the one the suite reads today\n' > "$p/tools/loop/tests/cases/run.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a sibling cases file' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/loop/tests/loop-selftest.sh --case driver#everyCaseDeclaresTheFilesItCanReach" \
    "a sibling cases file owes the declaration's own case first: $plan"
  return 0
}
case_gate_theSuitesOutputReachesTheConsoleWhileItRuns() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log pid out
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that prints, then works, then prints its summary: the first line is on the console while the suite
  # is still running only if the output is streamed rather than held in a variable.
  cat > "$d/suite.sh" <<'SUITE'
printf 'case: a note is read\n'
printf 'progress: the suite is still working\n' >&2
sleep 3
printf 'notes: all 1 cases passed\n'
SUITE
  # A path the profile's suite map gates, so the gate owes this suite and nothing else.
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Wait for the stand-in suite's own first line: the gate writes `gate: <command>` before it runs the suite and
  # the suite writes this line at its start, so it is the earliest moment a reader can tell streamed from replayed
  # — and waiting for it is independent of how long the gate's own start-up took (the comment above).
  out=""
  for _ in $(seq 600); do
    out=$(cat "$log")
    case "$out" in *'case: a note is read'*) break ;; esac
    sleep 0.05
  done
  assert_contains "$out" "gate: bash" "the suite is announced before it runs"
  assert_contains "$out" "case: a note is read" \
    "the suite's own first line reaches the console while the suite runs: $out"
  assert_not_contains "$out" "notes: all 1 cases passed" \
    "and the summary it has not printed yet does not: the output is streamed, not replayed"
  wait "$pid" || fail "the gate failed"
  out=$(cat "$log")
  assert_contains "$out" "progress: the suite is still working" \
    "the rest of the stream reaches the console as well, its stderr included"
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0" "and the gate's tally is read from the same run"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="1" failures="0"' \
    "the tally the run's own check reads carries that suite's numbers"
  return 0
}
case_gate_aCarrierAnotherRunWroteIsNotReadAsThisOnes() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out carriers run_id
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  cat > "$d/suite.sh" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # The carrier an earlier run of this tree wrote: a step this gate does not owe, carrying numbers of its own.
  mkdir -p "$d/tally"
  printf '<?xml version="1.0" encoding="UTF-8"?>\n<testsuite name="bash %s/other-suite.sh" tests="2" failures="1" errors="0" time="1800">\n  <system-out>LOOP-GATE-STEP: bash %s/other-suite.sh exceeded 1800 s</system-out>\n</testsuite>\n' \
    "$d" "$d" > "$d/tally/an-earlier-run.xml"
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 \
    || fail "the gate failed: $(cat "$log")"
  out=$(cat "$log")
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0 errors=0" \
    "the gate's own line carries the numbers of the suite it ran: $out"
  assert_contains "$out" "LOOP-GATE-TALLY: $d/tally run=" \
    "and the gate names the tally directory it wrote and the run that wrote it: $out"
  carriers=$(find "$d/tally" -name '*.xml' 2>/dev/null | sort)
  assert_eq "1" "$(printf '%s\n' "$carriers" | grep -c . || true)" \
    "the directory holds the one carrier this gate wrote, not the one an earlier run left: $carriers"
  out=$(cat "$d"/tally/*.xml 2>/dev/null)
  assert_contains "$out" 'tests="1" failures="0"' \
    "the tally the run's own check reads is the suite this gate ran"
  assert_not_contains "$out" 'failures="1"' "and no carrier an earlier run left is read as this one's"
  # The marker the tally carries, against the run the gate named: a carrier that arrives from elsewhere is told
  # apart from this run's without its mtime.
  run_id=$(sed -n 's/^LOOP-GATE-TALLY: .* run=\([0-9][0-9]*\)$/\1/p' "$log" | head -1)
  [ -n "$run_id" ] || fail "the gate named no run for the directory it wrote: $(cat "$log")"
  assert_contains "$out" "run=\"$run_id\"" "and the tally carries the run that wrote it"
  return 0
}
case_gate_aSecondGateRefusesWhileOneRuns() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that leaves the mark of having run: a refused gate must not reach it.
  cat > "$d/suite.sh" <<SUITE
: > "$d/suite-ran"
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # A gate of this tree that is still running holds the directory. This shell is that owner: its pid is alive for the
  # whole of this case, so the refusal is the live-owner one and not the dead-owner takeover.
  mkdir -p "$d/tally/.gate.lock"
  printf '%s %s\n' "$$" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$d/tally/.gate.lock/owner"
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1
  rc=$?
  out=$(cat "$log")
  assert_eq "4" "$rc" "a gate refused because another gate holds the tally directory exits 4: $out"
  assert_contains "$out" "LOOP-GATE-REFUSED: another gate of this tree holds $d/tally/.gate.lock (owner $$" \
    "and names the lock and the process holding it: $out"
  assert_not_contains "$out" "LOOP-GATE: tests=" \
    "a refused gate measured nothing and claims no numbers"
  [ ! -e "$d/suite-ran" ] || fail "the refused gate ran a step it owed"
  assert_contains "$(cat "$d/tally/.gate.lock/owner" 2>/dev/null)" "$$" \
    "and the lock it did not hold is left as it was found"
  return 0
}
case_gate_aStepEndsWithItsCommandNotWithItsWatchers() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out pid took start i line_seconds
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # The verdict, then a writer that outlives the suite and its own parent — the shape the case bound's watcher had.
  # 20 s is long enough that a step waiting for it is unmistakable and short enough that a red run is not a wait of
  # its own.
  cat > "$d/suite.sh" <<'SUITE'
( sleep 20 ) &
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Bounded, not `wait`: on HEAD the gate does not end while the writer lives, and a case that waited for it would
  # report the defect as its own wall clock. Eight seconds is four times what the step costs with no writer at all.
  for ((i = 0; i < 80; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "the step ran on after its command exited: still inside the gate ${took}s into a 20s writer that command left behind"
  fi
  wait "$pid" || fail "the gate failed: $(cat "$log")"
  out=$(cat "$log")
  line_seconds=$(printf '%s\n' "$out" | sed -n "s|^gate: bash $d/suite\\.sh — \([0-9][0-9]*\)s\$|\\1|p" | tail -1)
  [ -n "$line_seconds" ] || fail "the step's own line carries no duration: $out"
  [ "$line_seconds" -lt 8 ] \
    || fail "the step's wall clock (${line_seconds}s) covers the writer it left behind instead of its own command"
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0" \
    "and the verdict is still read from the stream the step wrote: $out"
  assert_contains "$out" "notes: all 1 cases passed" \
    "and the console carries the suite's own line, so the step loses nothing to the writer it left behind: $out"
  return 0
}
case_gate_aStepCannotReadTheCallersStdin() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out fifo rc pid i start took
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=10\n'
  } >> "$conf"
  # A suite whose first act is a read of its own stdin, then its own verdict. A step given an empty stdin gets
  # end-of-file at once and goes on to the summary; a step that inherited the caller's waits on that read.
  cat > "$d/suite.sh" <<'SUITE'
if read -r line; then
  printf 'notes: the step read %s\n' "$line"
else
  printf 'notes: the step read nothing\n'
fi
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # A stdin that delivers nothing: the fifo's writer side is held read-write for the case's whole life, so the open
  # never waits on a reader that may never come (issue #774) and no byte ever arrives — a read blocks exactly as a
  # read of the terminal does.
  fifo="$d/stdin.fifo"; mkfifo "$fifo"
  exec 8<> "$fifo"
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) < "$fifo" > "$log" 2>&1 &
  pid=$!
  # Bounded, not `wait`: on HEAD the step waits on that read until its own ten-second bound, and a case that waited
  # would report the defect as its own wall clock. Thirty seconds is three times the bound the profile names here.
  for ((i = 0; i < 300; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    exec 8>&-
    fail "the gate never returned: still inside a step whose command reads its stdin after ${took}s"
  fi
  wait "$pid"
  rc=$?
  exec 8>&-
  out=$(cat "$log")
  assert_eq "0" "$rc" "the gate ran the step that reads its stdin to completion: $out"
  assert_contains "$out" "notes: the step read nothing" \
    "the step's read returned end-of-file instead of reaching the caller's stdin: $out"
  assert_contains "$out" "LOOP-GATE: tests=1 failures=0" \
    "and the suite's own summary is the gate's verdict: $out"
  return 0
}
case_gate_aStepIsBoundedAndTheOverrunNamesIt() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out rc pid start took i
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=2\n'
  } >> "$conf"
  # A suite that prints, then waits for a writer of its own and never returns: its own line is what proves the gate
  # still read the stream it wrote, and the writer is what the bound has to end together with the step.
  cat > "$d/suite.sh" <<'SUITE'
printf 'notes: a case that never returns\n'
( sleep 30 ) &
wait
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Bounded, not `wait`: on HEAD no clock answers this step, so a case that waited for the gate would report the
  # defect as its own wall clock and the suite's bound would end the case rather than read the gate. Twenty seconds is
  # ten times the bound the profile names here.
  for ((i = 0; i < 200; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "the step ran past its bound: still inside the gate ${took}s into a suite that never returns, with the bound set to 2s"
  fi
  wait "$pid"; rc=$?
  out=$(cat "$log")
  assert_eq "1" "$rc" "a step the bound ended fails the gate instead of reporting it green: $out"
  assert_contains "$out" "the step overran its bound of 2s and was ended" \
    "the console names the step that overran and the bound that answered it: $out"
  assert_contains "$out" "notes: a case that never returns" \
    "and the suite's own line still reached the console, so the bound costs no output: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" "LOOP-GATE-STEP: bash $d/suite.sh exceeded 2 s" \
    "the tally names the step the bound ended, so a reader of the evidence sees which suite overran: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'errors="1"' \
    "and an ended step is an error of that step, not a suite that passed"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0"' \
    "with no case invented for the step that did not report one"
  assert_contains "$out" "LOOP-GATE: tests=" "the gate still prints its one verdict line: $out"
  return 0
}
case_gate_aStoppedStepIsNamedBeforeItsBound() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out rc pid start took i
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=10\n'
  } >> "$conf"
  # A suite that stops itself: it is alive, it wrote no status file, it has not overrun and its clock is short of the
  # bound, so the three arms the poll carried name nothing and only the bound ends it. Ten seconds is the bound here,
  # and the case's own wait gives the gate twice that to drain — the grace before the bound's `SIGKILL` included.
  cat > "$d/suite.sh" <<'SUITE'
printf 'notes: a case that stops itself\n'
kill -STOP "$$"
SUITE
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  start=$SECONDS
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  for ((i = 0; i < 400; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
  done
  took=$((SECONDS - start))
  if kill -0 "$pid" 2>/dev/null; then
    kill -TERM "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null
    fail "the gate never returned: still inside a step that stopped itself after ${took}s"
  fi
  wait "$pid"; rc=$?
  out=$(cat "$log")
  assert_eq "1" "$rc" "a step the bound ended fails the gate instead of reporting it green: $out"
  assert_line_count "$out" '— the step is stopped, not running \(state T\); the bound at 10s is the only thing that will end it' 1 \
    "the console names the stopped step once, with the state it read and the bound that will end it: $out"
  assert_contains "$out" "the step overran its bound of 10s and was ended" \
    "and the bound still ends it, so the line names a state instead of becoming a second bound: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'errors="1"' \
    "and the stopped step is still counted an error of the overrun, not a second kind of red: $(cat "$d"/tally/*.xml 2>/dev/null)"
  return 0
}
case_gate_aFailingSuiteIsReadFromTheSameStream() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  cat > "$d/suite.sh" <<'SUITE'
printf 'FAIL notes#aCaseThatFails — the reason it failed\n'
printf 'notes: 2 of 3 cases failed\n'
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a failing suite still fails the gate: $out"
  assert_contains "$out" "FAIL notes#aCaseThatFails — the reason it failed" \
    "the failing case's own line is on the console, which is where an operator reads the failure"
  assert_contains "$out" "LOOP-GATE: tests=3 failures=2" "the verdict carries the summary's numbers: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="3" failures="2"' \
    "and the tally is the summary the same stream carried, not a re-run's"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" "FAIL notes#aCaseThatFails" \
    "with the failure text kept, so the evidence names what went red"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'errors="0"' \
    "and a suite that reported its own failure count is not also an error"
  return 0
}
case_gate_aFailingSuiteWithNoSummaryInventsNoTest() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that dies before a single case can run: it writes no summary line at all.
  cat > "$d/suite.sh" <<'SUITE'
printf 'Could not create task :app:mergeNativeSbom\n' >&2
printf 'BUILD FAILED in 21s\n' >&2
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a suite that reported nothing still fails the gate: $out"
  assert_contains "$out" "LOOP-GATE: tests=0 failures=0 errors=1" \
    "the gate's line states the suite reported no case, and one error: $out"
  assert_contains "$out" "failing: bash $d/suite.sh" \
    "and it is still named as the suite that failed: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0" failures="0" errors="1"' \
    "the tally the run's own check reads invents no test: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_not_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="1"' \
    "no phantom case is recorded where none executed"
  return 0
}
case_gate_aCompiledStepsTallyIsNotHidden() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out visible f globbed
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD="./gradlew test"\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES=""\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # The command the profile names runs from the project root, which is where `./` resolves: a stub of that shape,
  # so the case reads the name the gate builds and nothing about Gradle.
  cat > "$p/gradlew" <<'GRADLEW'
printf 'notes: all 1 cases passed\n'
GRADLEW
  chmod +x "$p/gradlew"
  printf 'class A\n' > "$p/a.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  # A reader that lists the directory without `-A`: a dotfile is the one tally a plain `ls` does not print. The
  # directory also holds the gate's own log now (`tools/loop/gate.sh` writes it beside the tallies, issue #853), and
  # since #1181 a compiled delta owes the packaging step too — so what the assertion names is the pair and not a count:
  # a count of one would pass on a gate that packaged nothing, which is the failure the row exists to prevent.
  visible=$(ls -1 "$d"/tally 2>/dev/null | sort | tr '\n' ' ')
  assert_eq "gate.log gradlew_:app:assembleMobileDebug_--no-build-cache.xml gradlew_test.xml " "$visible" \
    "the compiled step's tally, the packaging step's tally and the gate's own log, and nothing else (issue #1181)"
  # …and the shell glob the round's evidence was read with finds the same two tallies, each under its command's own name.
  globbed=$({ for f in "$d"/tally/*.xml; do [ -f "$f" ] && basename "$f"; done; } | sort | tr '\n' ' ')
  assert_eq "gradlew_:app:assembleMobileDebug_--no-build-cache.xml gradlew_test.xml " "$globbed" \
    "a *.xml glob finds both tallies, each named after its command without the ./ prefix (the directory holds: $(ls -A "$d/tally" 2>/dev/null | tr '\n' ' '))"
  return 0
}
case_gate_aTestFailureIsAFailureNotAnError() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # One test task of a JVM build whose two cases failed, in the shape the task prints: the task line, the two
  # per-test lines, the error under each — and no `M of N cases failed` summary anywhere in the stream.
  cat > "$d/suite.sh" <<'SUITE'
printf '> Task :app:testMobileDebugUnitTest FAILED\n'
printf 'com.example.SpecTest > theFirstCase FAILED\n'
printf '    java.lang.AssertionError: expected:<14.0> but was:<7.0>\n'
printf '        at com.example.SpecTest.theFirstCase(SpecTest.java:42)\n'
printf 'com.example.SpecTest > theSecondCase FAILED\n'
printf '    java.lang.AssertionError at SpecTest.java:57\n'
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step whose own tests failed still fails the gate: $out"
  assert_contains "$out" "LOOP-GATE: tests=0 failures=2 errors=0" \
    "the two cases the step named are its failures, and it is not also an error: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0" failures="2" errors="0"' \
    "the tally the run's own check reads carries the same three numbers, no case invented: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_contains "$out" "com.example.SpecTest > theFirstCase FAILED" \
    "the failing case's own line is on the console, which is where an operator reads the failure"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'com.example.SpecTest > theSecondCase FAILED' \
    "and the tally keeps the failing cases' own lines as its failure text"
  return 0
}
case_gate_aLoneAssertionErrorIsNotACase() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A test task whose failure the stream reports without naming the case it was for: the task's own header, the
  # throwable under it, and no `<class> > <case> FAILED` line anywhere in the stream.
  cat > "$d/suite.sh" <<'SUITE'
printf '> Task :app:testMobileDebugUnitTest FAILED\n'
printf '    java.lang.AssertionError: expected:<1> but was:<2>\n'
exit 1
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step that failed without naming a case still fails the gate: $out"
  assert_contains "$out" "LOOP-GATE: tests=0 failures=0 errors=1" \
    "the step named no case, so it contributes the error and no failure: $out"
  assert_contains "$(cat "$d"/tally/*.xml 2>/dev/null)" 'tests="0" failures="0" errors="1"' \
    "the tally the run's own check reads states no case, no failure and one error: $(cat "$d"/tally/*.xml 2>/dev/null)"
  assert_contains "$out" "failing: bash $d/suite.sh" \
    "and the step is still named as the one that failed: $out"
  return 0
}
case_gate_aRedGateWritesTheLogItIsAttributedFrom() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/gate-attribute.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out log
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD="./gradlew test"\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES=""\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  cat > "$p/gradlew" <<'GRADLEW'
printf 'notes: all 1 cases passed\n'
GRADLEW
  chmod +x "$p/gradlew"
  printf 'class A\n' > "$p/a.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  log="$d/tally/gate.log"
  assert_contains "$out" "LOOP-GATE-LOG: $log" "the gate names the log it writes beside its tallies: $out"
  [ -f "$log" ] || fail "the gate wrote no log beside its tallies: $(ls -A "$d/tally" 2>/dev/null | tr '\n' ' ')"
  assert_contains "$(cat "$log")" 'gate: ./gradlew test' \
    "the log carries the step block the console printed: $(cat "$log")"
  assert_contains "$(cat "$log")" 'LOOP-GATE: tests=' "and the verdict line a reader takes the failing case from"
  # The one derivation of a red gate's facts reads this file and nothing else, so its answer is what the gate's own
  # log yields — a gate whose one case passed has no failing case to name.
  assert_contains "$(bash "$LOOP_ENGINE/../gate-attribute.sh" "$log")" 'case: none — every case this log reports passed' \
    "and tools/gate-attribute.sh reads the case out of the file the gate wrote"
  return 0
}
case_gate_theSummaryNamesWhatEachSuiteCost() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out tally seconds line_seconds
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite whose own wall clock is known to within a second: the gate's number has to carry it, and the number
  # is read out of the run rather than stated in the case — a hard-coded `2s` would pass on a suite that never
  # slept, which is the one thing this case must not do.
  cat > "$d/suite.sh" <<'SUITE'
sleep 2
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  assert_matches "$out" "gate: bash $d/suite\.sh — [0-9]+s" \
    "the suite's own line names how long it ran: $out"
  seconds=$(printf '%s\n' "$out" | sed -n 's/.*suite\.sh \([0-9][0-9]*\)s).*/\1/p' | tail -1)
  [ -n "$seconds" ] || fail "the gate's summary carries no duration beside the command: $out"
  [ "$seconds" -ge 2 ] || fail "the duration is below the suite's own sleep: ${seconds}s"
  # All three readers carry the same number, and the suite's own line is read out of the run rather than matched
  # by shape: a line that says the right thing about a wrong number would otherwise pass.
  line_seconds=$(printf '%s\n' "$out" \
    | sed -n "s|^gate: bash $d/suite\\.sh — \([0-9][0-9]*\)s\$|\\1|p" | tail -1)
  assert_eq "$seconds" "$line_seconds" \
    "the suite's own line carries the same number as the gate's summary: $out"
  tally=$(cat "$d"/tally/*.xml 2>/dev/null)
  assert_contains "$tally" "time=\"$seconds\"" \
    "and the tally the run's own check reads carries the same number: $tally"
  return 0
}
case_gate_independentStepsRunTogether() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out start took s tally
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-a;notes/*|./suite-b;notes/*|./suite-c"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=3\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # Three steps that share nothing: each sleeps the same 3 s and touches an output file of its own, so a step the
  # gate dropped is visible as the file it never wrote, and three steps run one at a time are visible in the clock.
  # The commands are named from the project root and kept short on purpose: a tally is named after its command and
  # only its first 80 characters survive, so three absolute paths under one scratch directory would share one file.
  for s in a b c; do
    cat > "$p/suite-$s" <<SUITE
sleep 3
: > "$d/touched-$s"
printf 'notes: all 1 cases passed\n'
SUITE
    chmod +x "$p/suite-$s"
  done
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  start=$SECONDS
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) \
    || fail "the gate failed: $out"
  took=$((SECONDS - start))
  # The sum is 9 s and the longest step is 3 s: 7 s is nearer the longest than the sum, and loose enough that a busy
  # host does not make a green engine red.
  [ "$took" -lt 7 ] \
    || fail "the gate spent ${took}s on three steps of 3 s each — nearer their sum than the longest, so they ran one at a time"
  for s in a b c; do
    [ -e "$d/touched-$s" ] || fail "the step of suite-$s never ran: the wave dropped a step"
  done
  assert_contains "$out" 'LOOP-GATE-POOL: ' "the log names the pool it ran under: $out"
  assert_contains "$out" 'LOOP-GATE: tests=3 failures=0' "every step's own case is in the verdict: $out"
  for s in a b c; do
    tally=$(cat "$d/tally/suite-$s.xml" 2>/dev/null)
    assert_contains "$tally" 'tests="1"' "suite-$s carries its own tally: $tally"
  done
  return 0
}
case_gate_aBaseRedStepIsSubtractedAndNamed() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base log out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one;notes/*|./suite-two"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # Two steps, both red before the change, one case each: the numbers each reports are its own.
  for s in one two; do
    cat > "$p/suite-$s" <<SUITE
printf 'FAIL notes#aCaseThatWasRed-$s\n'
printf 'notes: 1 of 2 cases failed\n'
exit 1
SUITE
    chmod +x "$p/suite-$s"
  done
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The pre-flight, taken on the base tree itself: it names each red step and the case that failed there, and that
  # output is what the state records — one reader of the shape, so the two gates below subtract the same pairs.
  log="$d/base-red.log"
  # 1 is a base that carries red — the measurement, not a failure: the command fails here only when it measured neither.
  rc=0
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base-red --base "$base" ) > "$log" 2>&1 || rc=$?
  case "$rc" in 0|1) : ;; *) fail "the pre-flight did not run (exit $rc): $(cat "$log")" ;; esac
  assert_contains "$(cat "$log")" 'LOOP-BASERED-STEP:./suite-one|1' \
    "the pre-flight names the red step and its count: $(cat "$log")"
  assert_contains "$(cat "$log")" 'LOOP-BASERED-CASE:./suite-two|notes#aCaseThatWasRed-two' \
    "and the case that failed beside it: $(cat "$log")"
  # The pre-flight is not the item's measurement: it holds no tally lock and leaves no carrier behind.
  [ -z "$(ls -A "$d/tally" 2>/dev/null)" ] || fail "the pre-flight wrote into the tally directory: $(ls -A "$d/tally")"
  # The change: one path the map owes both steps, and neither script's red touched by it.
  printf 'a changed note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  ( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" base-red --from "$log" --base "$base" ) \
    >/dev/null 2>&1 || fail "the pre-flight's output was not written into the state"
  assert_contains "$(jq -c '.run.baseRed' "$state")" 'notes#aCaseThatWasRed-two' \
    "the run's record carries the case the base was red for: $(jq -c '.run.baseRed' "$state")"
  # ── first half: red on the base and red for no new case is a carrier, subtracted and named ──────────────────
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "a step red on the base and red for no new case is not a red gate: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "the gate names the step it subtracted: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-two:1' "and the step beside it: $out"
  assert_contains "$out" 'tests=4 failures=0 errors=0' "the tally it subtracted from is the green one: $out"
  assert_contains "$out" 'base-red: ./suite-one:1, ./suite-two:1' "the verdict quotes the red it carried: $out"
  assert_contains "$(cat "$d/tally/gate.log" 2>/dev/null)" 'LOOP-GATE-BASERED:./suite-two:1' \
    "the gate's own log carries the line too: $(cat "$d/tally/gate.log" 2>/dev/null)"
  assert_contains "$(jq -c '.run.baseRedUsed.steps' "$state")" '"./suite-two":1' \
    "and the run's record says what the gate subtracted: $(jq -c '.run.baseRedUsed' "$state")"
  # ── second half: red on the base *and* red for a case the base never had is still red ──────────────────────
  cat > "$p/suite-two" <<'SUITE'
printf 'FAIL notes#aCaseThatWasRed-two\n'
printf 'FAIL notes#aNewCaseTheBaseNeverHad\n'
printf 'notes: 2 of 3 cases failed\n'
exit 1
SUITE
  chmod +x "$p/suite-two"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a case the base never had' >/dev/null 2>&1 \
    || fail "could not commit the new failing case"
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step red for a case the base never had is still red: $out"
  assert_contains "$out" '— failing: ./suite-two' "the verdict names that step: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "the carrier beside it is still subtracted and named: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-two:1' \
    "the step's own base-red pair leaves the tally: $out"
  case "$out" in *'LOOP-GATE-BASERED:./suite-two:2'*)
    fail "a step red for a new case had all of its red subtracted as the base's: $out" ;; esac
  assert_contains "$out" 'tests=5 failures=1' "the new case is counted and the base's pair is not: $out"
  return 0
}
case_gate_aStepsUnnamedRedIsPairedByItsLine() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base log out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-hygiene"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # A step that fails without naming a case: no case name pairs two such reds, so the line each prints is the only
  # pair a reader has, and the two halves below quote a different one and then the base's own (issue #1391).
  cat > "$p/suite-hygiene" <<'SUITE'
printf 'check-openspec-hygiene: the open change states no x-issue\n'
exit 1
SUITE
  chmod +x "$p/suite-hygiene"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  log="$d/base-red.log"
  # 1 is a base that carries red — the measurement, not a failure.
  rc=0
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base-red --base "$base" ) > "$log" 2>&1 || rc=$?
  case "$rc" in 0|1) : ;; *) fail "the pre-flight did not run (exit $rc): $(cat "$log")" ;; esac
  assert_contains "$(cat "$log")" \
    'LOOP-BASERED-LINE:./suite-hygiene|check-openspec-hygiene: the open change states no x-issue' \
    "the measurement records the line an unnamed red failed on: $(cat "$log")"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  ( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" base-red --from "$log" --base "$base" ) \
    >/dev/null 2>&1 || fail "the pre-flight's output was not written into the state"
  assert_contains "$(jq -c '.run.baseRedLine' "$state")" './suite-hygiene' \
    "the record carries the line beside the case names: $(jq -c '.run.baseRedLine' "$state")"
  assert_contains "$(jq -r '.run.baseRedLine | to_entries[] | .value' "$state")" 'the open change states no x-issue' \
    "and the line it carries is the one the base printed: $(jq -c '.run.baseRedLine' "$state")"
  # ── the first half: the same step red for a reason the base never had is the item's own red ─────────────────
  cat > "$p/suite-hygiene" <<'SUITE'
printf 'check-openspec-hygiene: map-updates requirement body 555 characters\n'
exit 1
SUITE
  chmod +x "$p/suite-hygiene"
  printf 'a changed note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a red of its own at the same step' >/dev/null 2>&1 \
    || fail "could not commit the item's own red"
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a step red for a reason the base never had is still red: $out"
  assert_not_contains "$out" 'LOOP-GATE-BASERED:./suite-hygiene' \
    "nothing of the step's red is subtracted, because the base's unnamed red was a different one: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED-UNNAMED:./suite-hygiene' \
    "and the gate says why the red stayed with the item: $out"
  # ── the second half: the base's own line again is a red the base carried, and it is subtracted ─────────────
  cat > "$p/suite-hygiene" <<'SUITE'
printf 'check-openspec-hygiene: the open change states no x-issue\n'
exit 1
SUITE
  chmod +x "$p/suite-hygiene"
  printf 'another changed note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base red again, unchanged' >/dev/null 2>&1 \
    || fail "could not commit the step's own red again"
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "a step red for the base's own reason, quoting the same line, is a carrier: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-hygiene:1' "and the gate names what it subtracted: $out"
  return 0
}
case_gate_theBaseStateIsMeasuredWhenTheGateFirstNeedsIt() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base wt out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one;notes/*|./suite-two"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # `suite-one` is red on the base, `suite-two` is green there: only the step the gate finds red may be measured.
  cat > "$p/suite-one" <<'SUITE'
printf 'FAIL notes#aCaseThatWasRed\n'
printf 'notes: 1 of 2 cases failed\n'
exit 1
SUITE
  cat > "$p/suite-two" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  chmod +x "$p/suite-one" "$p/suite-two"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The item's tree is a worktree of the project, and the project stays at the base — the layout a run works in, where
  # the gate measures the item's delta and the base state has to be measured somewhere the delta is not.
  wt="$d/wt"
  git -C "$p" worktree add -q "$wt" -b item "$base" >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  printf 'a changed note\n' > "$wt/notes/a.md"
  git -C "$wt" add -A >/dev/null 2>&1 && git -C "$wt" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the item's worktree"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  # Nothing measured the base before the gate ran: the run has no pre-flight left to take.
  assert_eq "null" "$(jq -r '.run.baseRed // "null"' "$state")" \
    "the run records no base state before a gate asks for one: $(jq -c '.run' "$state")"
  # ── the gate finds the step red, measures it on the base itself, and subtracts what it measured ──────────────────
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "the gate measured the step's base state and carried the red it found: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED-MEASURE:./suite-one' \
    "the gate names the step it goes to measure: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "and subtracts the pair the base carried: $out"
  assert_contains "$out" 'tests=3 failures=0 errors=0' "leaving a tally with no red of its own: $out"
  assert_eq "$(printf '%s' "{\"./suite-one\":[\"notes#aCaseThatWasRed\"]}")" \
    "$(jq -c '.run.baseRed' "$state")" \
    "the run's record holds the step it measured, and only that step: $(jq -c '.run.baseRed' "$state")"
  assert_eq "$base" "$(jq -r '.run.baseRedBase' "$state")" \
    "and names the commit the measurement was taken on: $(jq -c '.run.baseRedBase' "$state")"
  assert_contains "$(jq -c '.run.baseRedUsed.steps' "$state")" '"./suite-one":1' \
    "the gate in the worktree wrote the run's own record: $(jq -c '.run.baseRedUsed' "$state")"
  assert_contains "$(cat "$(dirname "$state")/base-red.log" 2>/dev/null)" 'LOOP-BASERED-STEP:./suite-one|1' \
    "the measurement's own output is kept beside the run: $(cat "$(dirname "$state")/base-red.log" 2>/dev/null)"
  # ── the second gate reads what the first measured, and measures nothing ──────────────────────────────────────────
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "the second gate carries the red the record already holds: $out"
  case "$out" in *'LOOP-GATE-BASERED-MEASURE:'*)
    fail "the second gate measured a step the run's record already held: $out" ;; esac
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "and subtracts the same pair from the record: $out"
  case "$out" in *'LOOP-GATE-BASERED-UNMEASURED:'*)
    fail "a step the record holds was reported as unmeasured: $out" ;; esac
  return 0
}
case_gate_aStepIsNotHandedTheItemsSession() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base canary var out rc vars handed seen declared
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  canary="$d/canary"
  # The step reports what it was handed, one line per fact, into a canary file: the gate keeps a suite's stdout to
  # itself, and a step's output is read from its own file, so a canary is the one place a case can read it from. The
  # value printed for an absent variable is `<unset>`, so a variable the gate handed over empty is still a red.
  #
  # The names are the gate's own declaration, read out of it rather than copied: a fact added to `item_session_vars` is
  # one the case then asserts, and a fact the adapter exports for a child but the list does not carry is named by the
  # second check below — the class is closed at the adapter's exports plus the switch, so a fact that leaks in between
  # the two is caught here instead of by paying the leg (issue #980).
  # The class the case asserts: the gate's own declaration, read out of it rather than copied, so a fact added to
  # `item_session_vars` is one the case then asserts. A tree that declares no list is the tree before this rule — the
  # class is then read from the adapter's exports and the switch instead, so the case names the facts the step was
  # handed rather than failing on a missing declaration. The second check closes the other side: a fact the adapter
  # exports for every child of the item and the list does not carry is named before any step runs (issue #980).
  declared=$(sed -n 's/^[[:space:]]*export \(LOOP_[A-Za-z_]*\)=.*$/\1/p' "$LOOP_ENGINE/../pi-child-events.sh" | sort -u)
  [ -n "$declared" ] || fail "the adapter exports no LOOP_ fact, so the class this case checks has no source"
  vars=$(sed -n '/^item_session_vars=(/,/)[[:space:]]*$/p' "$LOOP_ENGINE/gate.sh" \
    | sed -e '1s/^item_session_vars=(//' -e 's/\\[[:space:]]*$//' -e 's/)[[:space:]]*$//' \
    | tr -s '[:space:]' ' ')
  [ -n "$vars" ] || vars="$(printf '%s\n' $declared | tr '\n' ' ')LOOP_CHILD_EVENTS LOOP_BASE_RED"
  for var in $declared; do
    case " $vars " in
      *" $var "*) ;;
      *) fail "$var is exported for every child of the item and is not in the gate's item_session_vars, so a step is handed it" ;;
    esac
  done
  {
    printf '#!/usr/bin/env bash\n'
    printf ': > %s/canary\n' "$d"
    printf 'printf "RAN=1\\n" >> %s/canary\n' "$d"
    for var in $vars; do
      printf 'printf "%%s=%%s\\n" %s "${%s-<unset>}" >> %s/canary\n' "$var" "$var" "$d"
    done
  } > "$d/step.sh"
  chmod +x "$d/step.sh"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|%s/step.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The change the step is owed by: a path this profile gates, in a commit of its own — a gate asked for a delta
  # against its own HEAD owes nothing at all, and a step that never runs proves no absence.
  printf 'a changed note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  # The environment exactly as a child of the item hands it to this gate — every fact `run.sh` and
  # `tools/pi-child-events.sh` export for one child, and the switch a base-red measurement sets — so a step that sees
  # any of it is a step measured in the item's session.
  rc=0
  out=$( cd "$p" && \
    LOOP_CONF="$conf" \
    LOOP_TOOL_RESULT_MAX_CHARS=6000 \
    LOOP_REPEAT_READ=refuse \
    LOOP_CHILD_SESSION=item-worker-gate \
    LOOP_TOOL_RESULT_TRIM_RECORD="$d/tool-result-trims.log" \
    LOOP_TOOL_RESULT_LEDGER="$d/tool-result-ledger.tsv" \
    LOOP_CHILD_EVENTS="$d/events.jsonl" \
    LOOP_BASE_RED=off \
    bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ) || rc=$?
  assert_eq "0" "$rc" "the step is measured whatever session the gate was started in: $out"
  handed=$(cat "$canary" 2>/dev/null || true)
  seen=$(printf '%s' "$handed" | tr '\n' ' ')
  # The step ran at all, so the absences below are absences and not an empty canary.
  assert_contains "$handed" 'RAN=1' \
    "the step ran and reported what it was handed: [$seen] ($out)"
  for var in $vars; do
    assert_contains "$handed" "$var=<unset>" \
      "a measured step is the project's command and not a child of the item session, so it is handed no $var — it saw [$seen] ($out)"
  done
  return 0
}
case_gate_aFailingSuitesTallyIsUnchangedByItsNeighbours() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out rc tally failing ok_cases
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-ok;notes/*|./suite-red;notes/*|./suite-ok2"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=3\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  cat > "$p/suite-ok" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  # The failing step reports its own numbers: 3 cases, 2 of them failed. Its neighbours report one case each, so a
  # tally that borrowed from the step beside it cannot read as its own.
  cat > "$p/suite-red" <<'SUITE'
sleep 1
printf 'FAIL notes#aCaseThatFails — the reason it failed\n'
printf 'notes: 2 of 3 cases failed\n'
exit 1
SUITE
  cat > "$p/suite-ok2" <<'SUITE'
printf 'notes: all 1 cases passed\n'
SUITE
  chmod +x "$p/suite-ok" "$p/suite-red" "$p/suite-ok2"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "a failing step still fails the gate: $out"
  assert_contains "$out" 'LOOP-GATE: tests=5 failures=2' "the verdict is the three steps' own numbers: $out"
  failing=$(printf '%s\n' "$out" | sed -n 's/.*— failing:\(.*\)$/\1/p' | tail -1)
  case "$failing" in *suite-red*) : ;; *) fail "the failing step is not the failing one the verdict names: $failing" ;; esac
  case "$failing" in *suite-ok*) fail "a passing neighbour is named among the failing steps: $failing" ;; esac
  tally=$(cat "$d/tally/suite-red.xml" 2>/dev/null)
  assert_contains "$tally" 'tests="3" failures="2"' "the failing step's tally is its own summary: $tally"
  for s in ok ok2; do
    tally=$(cat "$d/tally/suite-$s.xml" 2>/dev/null)
    assert_contains "$tally" 'tests="1" failures="0"' "suite-$s keeps the numbers it reported beside a red step: $tally"
  done
  ok_cases=$(printf '%s\n' "$out" | grep -c 'notes: all 1 cases passed' || true)
  assert_eq "2" "$ok_cases" "each passing step's own line reached the console, once each: $out"
  return 0
}
case_gate_aPooledWavePrintsEachStepWholeWhenItEnds() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base log pid out s started a_line b_line block
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-a;notes/*|./suite-b"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=2\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # Two suites that share nothing, each printing a line at once and then working for 3 s: a live console carries
  # that line while the suite runs, and a buffered one carries it only once both steps of the wave have ended. Each
  # step also leaves a marker of its own, so the case knows a running wave when it sees one.
  for s in a b; do
    cat > "$p/suite-$s" <<SUITE
printf 'first-$s: the suite starts\n'
: > "$d/started-$s"
sleep 3
printf 'last-$s: the suite ends\n'
printf 'notes: all 1 cases passed\n'
SUITE
    chmod +x "$p/suite-$s"
  done
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  ( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1 &
  pid=$!
  # Both steps are running — each wrote its own marker after printing its first line — so a live console would
  # already carry those lines. The wait has a bound of its own (30 s): a gate that never started the wave fails
  # here rather than reading an empty log as a pass.
  started=0
  for _ in $(seq 600); do
    if [ -e "$d/started-a" ] && [ -e "$d/started-b" ]; then started=1; break; fi
    sleep 0.05
  done
  [ "$started" -eq 1 ] || fail "the two suites of the wave never started together: $(cat "$log")"
  out=$(cat "$log")
  assert_not_contains "$out" 'first-a: the suite starts' \
    "no step of a wave reaches the console while the wave runs: $out"
  assert_not_contains "$out" 'first-b: the suite starts' \
    "and the step beside it does not either: $out"
  wait "$pid" || fail "the gate failed: $(cat "$log")"
  out=$(cat "$log")
  # Each step's bytes are its own and together: the line it wrote first, the line it wrote last and its summary sit
  # between its own header and its own duration line, and the block that opens first is the profile's first command.
  a_line=$(printf '%s\n' "$out" | grep -n '^gate: \./suite-a' | head -1 | cut -d: -f1)
  b_line=$(printf '%s\n' "$out" | grep -n '^gate: \./suite-b' | head -1 | cut -d: -f1)
  [ -n "$a_line" ] && [ -n "$b_line" ] || fail "each step of the wave is announced on its own header: $out"
  [ "$a_line" -lt "$b_line" ] || fail "the blocks keep the profile's order: $out"
  block=$(printf '%s\n' "$out" | sed -n "${a_line},$((b_line - 1))p")
  assert_contains "$block" 'first-a: the suite starts' "the first step's own early line is in its own block: $block"
  assert_contains "$block" 'last-a: the suite ends' "with the line it printed later: $block"
  assert_contains "$block" 'notes: all 1 cases passed' "and its summary: $block"
  assert_not_contains "$block" 'first-b' "the step beside it does not print inside it: $block"
  block=$(printf '%s\n' "$out" | sed -n "${b_line},\$p")
  assert_contains "$block" 'first-b: the suite starts' "the second step's block is whole as well: $block"
  assert_contains "$block" 'last-b: the suite ends' "with both of its lines: $block"
  assert_contains "$out" 'LOOP-GATE: tests=2 failures=0' "and the verdict is the sum of the two steps: $out"
  return 0
}
case_gate_anEnginePathOwesTheRecordCheck() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p plan base
  d=$(scratch); p=$(new_project)
  mkdir -p "$p/tools/loop"
  printf '# an engine script\n' > "$p/tools/loop/run.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "loop-mutations.sh --check" \
    "a path under the engine owes the record check, so a stale record fails the gate: $plan"
  return 0
}
case_gate_anArchivedArtefactOwesNoBuild() {
  # files: tools/tests/fixtures/ tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p base plan compiled
  d=$(scratch); p=$(new_project)
  compiled=$(profile_value LOOP_GATE_COMPILED_CMD | tr ';' '\n' | sed -e 's/^[^|]*|//' | tail -n 1)
  [ -n "$compiled" ] || fail "the profile names no compiled command, so this case would prove nothing"

  mkdir -p "$p/openspec/changes/archive/x/evidence/gate-tallies"
  printf '<testsuite name="a" tests="1" failures="0"/>\n' \
    > "$p/openspec/changes/archive/x/evidence/gate-tallies/a.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an archived tally' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_not_contains "$plan" "$compiled" "an archived evidence tally owes no compiled command: $plan"
  assert_contains "$plan" "check-classification" "and the check the delta does owe is still named: $plan"

  # The fixture beside the build is the same defect in a second tree, which is why an exclusion for the archive
  # would have been an instance patched rather than the rule read. It is added with `-f`: the throwaway project
  # ignores every `build/` directory, and this path is one — in this repository the fixture is tracked.
  mkdir -p "$p/tools/tests/fixtures/gate-timings/root/app/build/test-results/x"
  printf '<testsuite name="b" tests="1" failures="0"/>\n' \
    > "$p/tools/tests/fixtures/gate-timings/root/app/build/test-results/x/TEST-b.xml"
  git -C "$p" add -f tools/tests/fixtures >/dev/null 2>&1 && git -C "$p" commit -qm 'a gate fixture' >/dev/null 2>&1 \
    || fail "could not commit the second change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_not_contains "$plan" "$compiled" "a fixture that mimics a test report owes no compiled command: $plan"
  return 0
}
case_gate_aModuleResourceOwesTheBuild() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p base plan compiled
  d=$(scratch); p=$(new_project)
  compiled=$(profile_value LOOP_GATE_COMPILED_CMD | tr ';' '\n' | sed -e 's/^[^|]*|//' | tail -n 1)
  [ -n "$compiled" ] || fail "the profile names no compiled command, so this case would prove nothing"

  mkdir -p "$p/app/src/main/res/values"
  printf '<resources/>\n' > "$p/app/src/main/res/values/strings.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a module resource' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "$compiled" "a module's resource still owes the build: $plan"

  printf '<lint><issue id="UnusedResources"/>\n' > "$p/app/lint.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a lint configuration' >/dev/null 2>&1 \
    || fail "could not commit the second change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "$compiled" "a module's lint configuration still owes the build: $plan"
  return 0
}
case_gate_theGateNamesTheProfileItRead() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out
  d=$(scratch); p=$(new_project)
  conf="$d/pinned.conf"
  fixture_conf "$conf"
  base=$(git -C "$p" rev-parse HEAD)

  # A profile pinned from outside the engine: the log names that file and says it is not the engine's own.
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$out" "LOOP-GATE-PROFILE: $conf" "the log names the profile the gate read: $out"
  assert_contains "$out" "not the profile beside this engine" \
    "and says a pinned profile is not the one this engine ships: $out"

  # The profile beside the engine is the tree whose paths the gate measures, and naming it is not a pin.
  out=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$out" "LOOP-GATE-PROFILE: $LOOP_ENGINE/loop.conf" \
    "a gate reads the profile beside its own engine by default: $out"
  assert_not_contains "$out" "pinned" "and does not call its own profile a pinned one: $out"
  return 0
}
case_gate_aThirdFullRunInOneSessionIsRefused() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base events out status i first_tree last_tree recorded_head
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  # One cheap step and nothing else: the delta must owe exactly one command, so that "the scoped command" is a line
  # a reader can point at, and the gate must cost seconds twice over.
  {
    printf 'LOOP_GATE_COMPILED_CMD=\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=\n'
    printf 'LOOP_GATE_FIRST_STEPS=\n'
    printf 'LOOP_GATE_SUITES="notes/*|true"\n'
    printf 'LOOP_GATE_TALLY_DIR=\n'
    printf 'LOOP_GATE_RUNS_MAX=2\n'
  } >> "$conf"
  grep -qx 'LOOP_GATE_RUNS_MAX=2' "$conf" || fail "this case could not record the run bound it measures"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  # The stream a child's adapter keeps, in the one fact the gate reads from it: the child's own session id. The runs
  # themselves are recorded by the gate that made them, so what this case drives is the real thing three times.
  events="$d/events.jsonl"
  printf '{"type":"session","version":"3","id":"01a1a18a","cwd":"%s"}\n' "$p" > "$events"
  one_run() { ( cd "$p" && LOOP_CONF="$conf" LOOP_CHILD_EVENTS="$events" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 ); }

  # A first and a second full run are measurements: each runs the step the delta owes and leaves its own record.
  for i in 1 2; do
    out=$(one_run); status=$?
    assert_eq "0" "$status" "full run $i of the gate in one child measures the step the delta owes: $out"
    assert_not_contains "$out" "LOOP-GATE-REFUSED" "and nothing refuses it: $out"
    assert_contains "$out" "LOOP-GATE: " "it reports the gate's own verdict: $out"
    assert_contains "$out" "LOOP-GATE-TREE: head=" "and names the tree it measured (issue #819): $out"
  done

  # The record names that tree, and not only the child that paid for the run (issue #819): the commit the measurement
  # was taken on and a digest of the change itself, so a run over a corrected tree is a record a reader can tell apart
  # from the run over the tree the gate saw.
  recorded_head=$(awk -F'\t' '{print $3}' "$events.gate-runs" | sed -n 's/^head=\([^ ]*\) diff=.*/\1/p' | sort -u)
  assert_eq "$(git -C "$p" rev-parse HEAD)" "$recorded_head" \
    "each record names the commit the run measured: $recorded_head"
  first_tree=$(awk -F'\t' 'NR == 1 {print $3}' "$events.gate-runs")
  [ -n "$(printf '%s' "$first_tree" | sed -n 's/^head=[^ ]* diff=\([0-9a-f][0-9a-f]*\)$/\1/p')" ] || \
    fail "the record carries a digest of the change it measured: $first_tree"

  # The third is refused: it names the runs already made, names the bound, and prints the command the delta owes
  # instead of running it.
  out=$(one_run); status=$?
  assert_eq "3" "$status" "the third full run in one child is refused, with the refusal's own status: $out"
  assert_contains "$out" "LOOP-GATE-REFUSED: 2 full runs of this gate" "the refusal says how many it counted: $out"
  assert_contains "$out" "LOOP_GATE_RUNS_MAX=2" "and names the recorded bound it counted against: $out"
  assert_contains "$out" "earlier run: gate.sh --base $base" "it names the runs already made: $out"
  assert_contains "$out" "scoped: true" "and the command the delta owes instead of a third full round: $out"
  assert_contains "$out" "tree: head=" "it names the tree each earlier run measured (issue #819): $out"
  assert_not_contains "$out" "LOOP-GATE: tests=" "the refused run measured nothing and claims no verdict: $out"
  assert_eq "2" "$(grep -c '' "$events.gate-runs")" \
    "and only the two measurements were recorded, never the run that was refused"

  # `--plan` runs no step, so it is not a run: it is never refused and never counted — it is the answer a refused run
  # is handed.
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_CHILD_EVENTS="$events" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  status=$?
  assert_eq "0" "$status" "a plan is not a run and is not refused: $out"
  assert_eq "true" "$out" "and it prints the command the delta owes, which is what a refused run is handed"
  assert_eq "2" "$(grep -c '' "$events.gate-runs")" "a plan leaves no record: it measured nothing"

  # The record carries the child it was made in: the run's own phase split gives the gate child its first full run, so
  # a new `session` line in the stream starts the count at nothing.
  printf '{"type":"session","version":"3","id":"01a1a18b"}\n' >> "$events"
  # A correction that follows a gate is a tree the gate never saw (issue #819) — the state
  # `openspec/changes/archive/2026-10-22-fix-staging-leftover-discovered-as-map/tasks.md` §5.6 claims and its
  # `evidence/gate/` does not carry. The commit does not move; the digest of the change does, and the two records
  # already made keep the tree they measured.
  printf 'a corrected note\n' > "$p/notes/a.md"
  out=$(one_run); status=$?
  assert_eq "0" "$status" "the runs a previous child made are not charged to this one: $out"
  assert_not_contains "$out" "LOOP-GATE-REFUSED" "so a child that has not run this gate is not refused: $out"
  last_tree=$(awk -F'\t' 'END {print $3}' "$events.gate-runs")
  [ "$last_tree" != "$first_tree" ] || \
    fail "a tree corrected after the gate is a tree the gate never saw: $last_tree"
  assert_eq "$first_tree" "$(awk -F'\t' 'NR == 1 {print $3}' "$events.gate-runs")" \
    "and the records already made keep the tree they measured"
  assert_contains "$out" "LOOP-GATE-TREE: $last_tree" "and the console names the tree it measured: $out"
  return 0
}
case_gate_theGateAndTheRoundNameOneTree() {
  # files: tools/loop/gate.sh tools/loop/layout.tsv tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base events out gate_diff round_diff corrected
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  # One cheap step and nothing else, so the gate costs a second and writes no tally of its own.
  {
    printf 'LOOP_GATE_COMPILED_CMD=\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=\n'
    printf 'LOOP_GATE_FIRST_STEPS=\n'
    printf 'LOOP_GATE_SUITES="notes/*|true"\n'
    printf 'LOOP_GATE_TALLY_DIR=\n'
    printf 'LOOP_GATE_RUNS_MAX=0\n'
  } >> "$conf"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  events="$d/events.jsonl"
  printf '{"type":"session","version":"3","id":"01a1a18a","cwd":"%s"}\n' "$p" > "$events"
  # The moment the gate names its tree: before its first step, so nothing the gate writes is in the tree yet.
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_CHILD_EVENTS="$events" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  gate_diff=$(printf '%s\n' "$out" | sed -n 's/^LOOP-GATE-TREE: .*diff=\([0-9a-f][0-9a-f]*\)$/\1/p')
  [ -n "$gate_diff" ] || fail "the gate names the tree it measured: $out"
  # The moment the round derives its identity: the same derivation the run calls, sourced and run the way `run.sh`
  # runs it, and after the gate has written its evidence into the change directory.
  identity_of() {
    ( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_identity "$2" "$3"' _ "$LOOP_ENGINE" "$p" "$1" |
      sed -n 's/^.*diff=\([0-9a-f][0-9a-f]*\)$/\1/p' )
  }
  mkdir -p "$p/openspec/changes/demo/evidence"
  printf '<testsuite name="demo" tests="1" failures="0"/>\n' > "$p/openspec/changes/demo/evidence/gate.xml"
  round_diff=$(identity_of "$base")
  assert_eq "$gate_diff" "$round_diff" \
    "the gate's tree and the tree the round is handed are one digest, so the evidence a gate writes cannot read as a correction"
  # …and a correction that is not generated output does move it: that is the state §5.6 describes, and the reviewer's
  # item 3 has to be able to see it.
  printf 'a corrected note\n' >> "$p/notes/a.md"
  corrected=$(identity_of "$base")
  [ -n "$corrected" ] && [ "$corrected" != "$gate_diff" ] || \
    fail "a tree corrected after the gate is a tree the gate never saw: $corrected"
  # One derivation, and not a copy of it at either moment: a second path set cannot be constructed at one caller only.
  assert_contains "$(cat "$LOOP_ENGINE/gate.sh")" 'loop_change_identity "$LOOP_ROOT" "$base"' \
    "the gate derives the identity the one derivation gives"
  # The round's diff is derived in the file that owns it (`write_review_diff`, `tools/loop/layout.tsv`), so the
  # assertion reads the engine's scripts as one set rather than one file the move could leave behind.
  assert_contains "$(cat "$LOOP_ENGINE"/*.sh)" 'loop_change_identity "$worktree"' \
    "and so does the round's diff"
  return 0
}
case_gate_aMovedChangeNamesTheSameTree() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base before unarchived moved committed evidence_only repaired
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  # The throwaway project carries this repository's two ignore rules, because the defect is what they do to the
  # digest: a change that is being worked is a directory git does not see at all.
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  # The one derivation, sourced and run the way `run.sh` runs it, over the run's own base regardless of the range a
  # round's diff is taken over.
  change_identity_of() {
    ( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_identity "$2" "$3"' \
        _ "$LOOP_ENGINE" "$p" "$base" | sed -n 's/^.*diff=\([0-9a-f][0-9a-f]*\)$/\1/p' )
  }
  before=$(change_identity_of)
  [ -n "$before" ] || fail "the tree with no change of its own names a digest: $before"

  mkdir -p "$p/openspec/changes/demo/evidence"
  printf '# proposal\n' > "$p/openspec/changes/demo/proposal.md"
  printf '# design\n' > "$p/openspec/changes/demo/design.md"
  printf '<testsuite name="demo" tests="1" failures="0"/>\n' > "$p/openspec/changes/demo/evidence/gate.xml"
  unarchived=$(change_identity_of)
  [ "$before" != "$unarchived" ] || \
    fail "a change being worked is in the tree the gate names, evidence or not: $unarchived"

  # The archive's move — the same files under the date-prefixed name — is a rename and not a correction.
  mkdir -p "$p/openspec/changes/archive"
  mv "$p/openspec/changes/demo" "$p/openspec/changes/archive/2026-11-10-demo"
  moved=$(change_identity_of)
  assert_eq "$unarchived" "$moved" \
    "the archive's move of a change nobody corrected is the tree the gate measured"

  # …and the commit the archive lands as carries the same change, so the round after it reads one tree too.
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the archived change' >/dev/null 2>&1 \
    || fail "could not commit the archived change in the throwaway repository"
  committed=$(change_identity_of)
  assert_eq "$unarchived" "$committed" \
    "a committed archive of the change is still the tree the gate measured"

  # The gate writes its own evidence after it has named its tree, so the evidence trees leave the derivation out —
  # including the half of it the change's own files add.
  printf '<testsuite name="demo" tests="1" failures="1"/>\n' \
    > "$p/openspec/changes/archive/2026-11-10-demo/evidence/gate.log"
  evidence_only=$(change_identity_of)
  assert_eq "$unarchived" "$evidence_only" \
    "the evidence a gate writes after naming its tree is not a correction of it"

  # …while a file of the change that is not generated output, rewritten after the gate, is: item 3 has to see it.
  printf '# design, corrected\n' > "$p/openspec/changes/archive/2026-11-10-demo/design.md"
  repaired=$(change_identity_of)
  [ -n "$repaired" ] && [ "$repaired" != "$unarchived" ] || \
    fail "a change's own file rewritten after the gate is a tree the gate never saw: $repaired"
  return 0
}
case_gate_aRedGateRestoresTheChangeToItsUnarchivedName() {
  # files: tools/loop/lib.sh tools/loop/loop.conf tools/loop/child.sh tools/loop/evidence.sh tools/loop/leftovers.sh tools/loop/run.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf out status
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  printf 'openspec/changes/*/\n!openspec/changes/archive/\n' >> "$p/.gitignore"
  mkdir -p "$p/notes" && printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  mkdir -p "$p/openspec/changes/archive/2026-11-10-demo/evidence"
  printf '# proposal\n' > "$p/openspec/changes/archive/2026-11-10-demo/proposal.md"
  restore() {
    ( cd "$p" && LOOP_CONF="$conf" bash -c '. "$1/lib.sh"; loop_resolve; loop_change_restore "$2" demo' \
        _ "$LOOP_ENGINE" "$p" 2>&1 )
  }
  # A change the gate did not pass is a change nobody may read as archived: the helper the run calls moves it back.
  out=$(restore); status=$?
  assert_eq "0" "$status" "the restore a red gate owes the item succeeds: $out"
  assert_contains "$out" "LOOP-CHANGE-RESTORED: openspec/changes/archive/2026-11-10-demo → openspec/changes/demo" \
    "and names the move it made: $out"
  [ -d "$p/openspec/changes/demo" ] || fail "the change is back under its unarchived name"
  [ ! -d "$p/openspec/changes/archive/2026-11-10-demo" ] || fail "and the archived name is gone"
  # A second restore has nothing to move, and says so instead of moving something else.
  out=$(restore); status=$?
  assert_eq "1" "$status" "a change nobody archived is not restored twice: $out"
  assert_contains "$out" "LOOP-CHANGE-RESTORE-REFUSED:" "and the refusal names itself: $out"
  # The run is what asks for it, and only over a gate whose tally is red: a restore after a green gate would
  # unarchive a change the item is about to land.
  assert_contains "$(cat "$LOOP_ENGINE/run.sh")" 'loop_change_restore "$worktree"' \
    "the run restores a change whose gate did not pass"
  assert_contains "$(cat "$LOOP_ENGINE/run.sh")" 'gate_tally_state "$gate_tally_at_restore")' \
    "and takes that decision from the gate's own tally"
  assert_contains "$(cat "$LOOP_ENGINE/run.sh")" '"$gate_did_not_pass" -eq 1' \
    "so a tally that passed moves nothing"
  return 0
}
case_gate_theGateCompletesTheChangeBeforeTheGate() {
  # files: tools/loop/prompts/ tools/loop/evidence-check.sh tools/tooling.json
  local gate tail deferred
  gate=$(cat "$LOOP_ENGINE/prompts/worker-gate.md")
  tail=$(cat "$LOOP_ENGINE/prompts/worker-tail.md")
  deferred=$(cat "$LOOP_ENGINE/prompts/gate-deferred.md")
  assert_contains "$gate" 'Complete the change before you run the gate' \
    "the gate child completes the change first: $gate"
  assert_contains "$gate" 'tools/loop/evidence-check.sh' \
    "the mechanical pointer check is done before the gate measures the tree"
  assert_contains "$gate" 'openspec archive --yes' \
    "and the archive, with the delta it merges, is written before the gate"
  assert_contains "$gate" 'those two names have to be one' \
    "and the child is told why the order is the rule, not a preference: $gate"
  assert_not_contains "$tail" 'Archive the change' \
    "the tail archives nothing: the change is archived before the gate"
  assert_not_contains "$tail" 'bash tools/loop/evidence-check.sh' \
    "and repairs no pointer, so it writes no path outside the generated trees"
  assert_contains "$tail" 'writes no path outside' \
    "which the tail is told as the rule its phase follows: $tail"
  assert_contains "$deferred" 'archived before the gate' \
    "and the change child's own section names the order: $deferred"
  # The two shapes tell the same child opposite things unless each defers to the other (issue #837's review): the
  # deferred shape's archive belongs to the gate child, while in the one-child shape the child *is* the gate child and
  # `gate-own.md` hands it the archive — so `worker.md` names that section as the exception and this asserts both halves.
  assert_contains "$(cat "$LOOP_ENGINE/prompts/worker.md")" 'unless the gate section below is your own' \
    "the change child's own prompt points at the section that makes the archive its own"
  assert_contains "$(cat "$LOOP_ENGINE/prompts/gate-own.md")" 'the change child is
this child in this shape' \
    "and that section says whose the archive is, in the one-child shape and in a rework round"
  return 0
}
case_gate_theChildReadsTheProfileOfTheTreeItWorksIn() {
  # files: tools/issues/ tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p log pin
  d=$(scratch); p=$(new_project)
  # The fixture's worktree carries an engine of its own, the way the project's does: a profile beside it, and the
  # library every one of the engine's readers shares.
  mkdir -p "$p/tools/loop" "$p/tools/issues"
  cp -r "$LOOP_ENGINE"/. "$p/tools/loop/" || fail "could not copy the engine into the throwaway project"
  cp "$LOOP_PROJECT_ROOT/tools/issues/lib.sh" "$p/tools/issues/lib.sh" \
    || fail "could not copy the issue tooling's library into the throwaway project"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine of its own' >/dev/null 2>&1 \
    || fail "could not commit the engine in the throwaway repository"

  export GH_STUB_DIR; GH_STUB_DIR=$(scenario one)
  export LOOP_CHILD_PROFILE_LOG="$d/child.log"; : > "$LOOP_CHILD_PROFILE_LOG"
  # The worker's own two facts: the profile the run handed its environment, and the profile the gate of the tree it
  # works in resolves when it runs there. Nothing else of the item's action matters to this case.
  stub_write "$d" "$STUB_WORKER_REPORT" 'VERDICT: PASS' \
    'if [ "$1" = worker-prompt.md ]; then
       printf "handed=%s\n" "${LOOP_CONF:-<none>}" >> "$LOOP_CHILD_PROFILE_LOG"
       bash ./tools/loop/gate.sh --base "$(git rev-parse HEAD)" >> "$LOOP_CHILD_PROFILE_LOG" 2>&1 || true
     fi'
  run_loop "$p" --items 1 --minutes 90 >/dev/null || fail "the run failed"

  log=$(cat "$LOOP_CHILD_PROFILE_LOG")
  pin="$p/.pi/worktrees/loop/tools/loop/loop.conf"
  assert_contains "$log" "LOOP-GATE-PROFILE: $pin" \
    "the gate of the tree the child works in reads the profile beside that tree's engine: $log"
  assert_contains "$log" "handed=<none>" "and the run hands the child no profile of its own: $log"
  return 0
}
case_gate_theDeltaHandsASuiteTheBaseItMeasured() {
  # files: tools/loop/ tools/loop/gate.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base plan
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="tools/loop/*|tools/narrow.sh --from-git {base};notes/*|notes-check"\n'
  } >> "$conf"

  mkdir -p "$p/tools/loop" && printf 'a tool\n' > "$p/tools/loop/a.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'an engine path' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "tools/narrow.sh --from-git $base" \
    "the suite is handed the base the gate resolved: $plan"
  assert_not_contains "$plan" "{base}" "and no token reaches a shell: $plan"
  assert_not_contains "$plan" "notes-check" "a suite the delta does not owe is not handed it: $plan"
  return 0
}
case_gate_theBaseIsReadFromTheRunNotFromTheRemote() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/state.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf stale record tip out
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  # A suite that measures nothing and names its summary, so a gate that owes it says so in its own line.
  printf 'printf "notes: all 1 cases passed\\n"\n' > "$d/suite.sh"
  stale=$(git -C "$p" rev-parse HEAD)
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  record=$(git -C "$p" rev-parse HEAD)
  printf 'a second note\n' > "$p/notes/b.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a landing' >/dev/null 2>&1 \
    || fail "could not commit the landing in the throwaway repository"
  tip=$(git -C "$p" rev-parse HEAD)
  git -C "$p" update-ref refs/remotes/origin/main "$stale" \
    || fail "could not park the remote ref where the measurement found it"
  LOOP_CONF="$conf" run_state "$p" init --items 1 --minutes 90 --base "$record" >/dev/null \
    || fail "could not record the run's base"

  # Both the record and the branch answer, and the branch has moved since the record was written: its tip is the base,
  # so the delta is the working tree and nothing is owed — the whole of what the stale remote cost.
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" 2>&1 ) || fail "the gate failed: $out"
  assert_contains "$out" "LOOP-GATE-BASE: $tip (from the base branch main)" \
    "the base is the base branch's tip, and the line names that source: $out"
  assert_not_contains "$out" "gate: bash $d/suite.sh" \
    "the suite a stale base would have owed is not run over work the branch already carries: $out"
  assert_not_contains "$out" "$stale" "the remote's stale commit is not the base this gate measured: $out"

  # The argument is the first source, and it is handed back as such.
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$record" 2>&1 ) \
    || fail "the gate failed with an explicit base: $out"
  assert_contains "$out" "LOOP-GATE-BASE: $record (from --base)" \
    "a --base the tree knows and HEAD carries is the base, named as its source: $out"
  assert_contains "$out" "gate: bash $d/suite.sh" "and the delta since it owes the suite: $out"

  # Nor is the remote the record's substitute: with no base branch to take a merge-base against, the run's own record
  # answers before `origin/main` does.
  out=$( cd "$p" && LOOP_CONF="$conf" LOOP_BASE_REF=no-such-base-branch bash "$LOOP_ENGINE/gate.sh" 2>&1 ) \
    || fail "the gate failed with no base branch: $out"
  assert_contains "$out" "LOOP-GATE-BASE: $record (from the run's record)" \
    "the recorded base answers when the base branch does not, and the line names that source: $out"
  assert_not_contains "$out" "(from origin/main)" "the stale remote is the last source, never the first: $out"
  return 0
}
case_gate_theDeclarationCaseIsOwedFirst() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/gate.sh tools/loop/loop.conf tools/loop/prompts/worker.md tools/pi-child-events.sh tools/tooling.json
  local d p base plan first suite build compiled prompt
  d=$(scratch); p=$(new_project)
  # The build's own command is the profile's, never a literal this engine owns, so the portability check has no edge
  # to report here.
  compiled=$(profile_value LOOP_GATE_COMPILED_CMD | tr ';' '\n' | sed -e 's/^[^|]*|//' | tail -n 1)
  [ -n "$compiled" ] || fail "the profile names no compiled command, so this case would prove nothing"

  # One delta that writes a case and touches a compiled file: the reach case is owed by the first path and the build
  # and the suites by the others, which is the only shape in which "first" can be read as an order.
  mkdir -p "$p/app/src/main" "$(dirname "$p/tools/loop/tests/loop-cases.sh")"
  printf '# a case\n' > "$p/tools/loop/tests/loop-cases.sh"
  printf 'class App\n' > "$p/app/src/main/App.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a case and a compiled file' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$LOOP_ENGINE/loop.conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )

  # The line a command is on, because "before" is an order and the plan is the only place it is written.
  line_of() { printf '%s\n' "$plan" | awk -v pat="$1" 'index($0, pat) { print NR; exit }'; }
  first=$(line_of '--case driver#everyCaseDeclaresTheFilesItCanReach')
  [ -n "$first" ] || fail "a delta that writes a case owes the case that reads the declaration: $plan"
  suite=$(line_of "--from-git $base")
  [ -n "$suite" ] || fail "the suite the declaration case narrows is still owed: $plan"
  build=$(line_of "$compiled")
  [ -n "$build" ] || fail "the build a compiled path owes is still owed: $plan"
  assert_eq "1" "$first" "the declaration case is owed before every suite and before the build: $plan"
  [ "$first" -lt "$suite" ] || fail "the declaration case is owed before the suite that refuses it: $plan"
  [ "$first" -lt "$build" ] || fail "the declaration case is owed before the build: $plan"

  # And the child's own step: a worker whose diff writes a `# files:` line runs the plan's first line before
  # anything else, because a gate round is what the order above saves and the attempt is what this one saves. The
  # prompt is an engine template, so it is asserted for the pointer to the plan and for no project value: a case name
  # or a command written there would arrive in a foreign project's child and name work that project does not have.
  prompt=$(cat "$LOOP_PROJECT_ROOT/tools/loop/prompts/worker.md" 2>&1) || fail "the worker prompt is not readable: $prompt"
  assert_contains "$prompt" "plan's first line" \
    "the worker's own step sends the child to the plan's first line"
  assert_not_contains "$prompt" 'driver#everyCaseDeclaresTheFilesItCanReach' \
    "and names no case of this project, which a foreign project does not have"
  return 0
}
case_gate_aGreenLogNamesNoFailingCase() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  cat > "$d/green.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
LOOP-GATE-STEP-BOUND: 1800s per step — a step that reaches it is ended, named and counted as an error
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
> Task :app:testMobileDebugUnitTest
com.naviveylin.ui.MapScreenTest > theMapIsDrawn PASSED
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — 345s
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234
driver#aCase| a line a case printed while it ran
loop-selftest: all 190 cases passed (JDK 17, offline, no token, no sandbox)
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234 — 12s
LOOP-GATE: tests=198 failures=0 errors=0 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 345s, tools/loop/tests/loop-selftest.sh --from-git abc1234 12s)
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/green.log" 2>&1) \
    || fail "the reader refused a green log: $out"
  assert_contains "$out" 'verdict: tests=198 failures=0 errors=0' "the verdict is the gate's own numbers: $out"
  assert_contains "$out" 'case: none — every case this log reports passed' "a green log names no failing case: $out"
  assert_not_contains "$out" 'rerun:' "and no command is printed for a case that did not fail: $out"
  assert_not_contains "$out" 'file:line:' "…and no location either: $out"
  return 0
}
case_gate_aFailingCaseCarriesItsFactsAndItsRerun() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  cat > "$d/red.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
> Task :app:testMobileDebugUnitTest FAILED
com.naviveylin.ui.MapScreenTest > theMapIsDrawn FAILED
    java.lang.AssertionError: expected:<14.0> but was:<7.0>
        at com.naviveylin.ui.MapScreenTest.theMapIsDrawn(MapScreenTest.kt:198)
        at java.base/java.lang.reflect.Method.invoke(Method.java:580)
8 tests completed, 1 failed
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — 345s
LOOP-GATE: tests=8 failures=1 errors=0 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 345s) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/red.log" 2>&1) \
    || fail "the reader refused a red log: $out"
  assert_contains "$out" 'step: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache' \
    "the failed step is the gate's own line: $out"
  assert_contains "$out" 'case: com.naviveylin.ui.MapScreenTest > theMapIsDrawn' "the failing case: $out"
  assert_contains "$out" 'file:line: MapScreenTest.kt:198' "the location the log printed: $out"
  assert_contains "$out" 'error: java.lang.AssertionError: expected:<14.0> but was:<7.0>' \
    "the failure's own first line, not its location: $out"
  # The flake line is a recorded blank and says so: §4d decides what a red case is, and a reader must not read
  # "no" about a case nobody classified.
  assert_contains "$out" 'flake: not recorded — this tree keeps no flake list' \
    "the flake line states what is recorded: $out"
  assert_contains "$out" 'rerun: ./gradlew :app:testMobileDebugUnitTest --tests "com.naviveylin.ui.MapScreenTest" -PforceTests -PjvmTestsOnly --no-build-cache' \
    "the rerun is the log's own task and flags with the failing class: $out"
  # One fact per line, because a block a child can read in one call is the whole point of the command.
  assert_eq "7" "$(printf '%s\n' "$out" | grep -c .)" "seven lines, one fact each: $out"
  return 0
}
case_gate_twoFailuresNameTheFirstAndCountTheRest() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  cat > "$d/two.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234
driver#someOtherCase| a line a passing case printed
PASS driver#someOtherCase
driver#aCaseThatBlocksIsEndedByItsOwnBound|   the case ended at its bound, status 124 (tools/loop/tests/loop-cases.sh:6690)
FAIL driver#aCaseThatBlocksIsEndedByItsOwnBound
FAIL driver#aCaseThatLeavesAProcessBehindIsSweptWithIt
loop-selftest: 2 of 190 cases failed
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234 — 240s
LOOP-GATE: tests=190 failures=2 errors=0 (tools/loop/tests/loop-selftest.sh --from-git abc1234 240s) — failing: tools/loop/tests/loop-selftest.sh --from-git abc1234
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/two.log" 2>&1) \
    || fail "the reader refused a two-failure log: $out"
  assert_contains "$out" 'verdict: tests=190 failures=2 errors=0 — 1 failing step' \
    "the verdict keeps the gate's counts: $out"
  assert_contains "$out" 'case: driver#aCaseThatBlocksIsEndedByItsOwnBound' "the first failing case: $out"
  assert_contains "$out" 'others: driver#aCaseThatLeavesAProcessBehindIsSweptWithIt' \
    "and the block names the other one, so two failures are not read as one: $out"
  assert_contains "$out" 'error: the case ended at its bound, status 124 (tools/loop/tests/loop-cases.sh:6690)' \
    "the case's own printed reason, without the relay's prefix: $out"
  assert_contains "$out" 'file:line: tools/loop/tests/loop-cases.sh:6690' "the location its reason carried: $out"
  assert_contains "$out" 'rerun: tools/loop/tests/loop-selftest.sh --from-git abc1234 --case driver#aCaseThatBlocksIsEndedByItsOwnBound' \
    "the rerun keeps the step's words and selects the one case: $out"
  return 0
}
case_gate_aStepThatNamesNoCaseIsAttributedByItsStep() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out
  d=$(scratch)
  # The shape #268 measured: a compiled step that died at configuration, `tests=0 failures=0 errors=1`, no case ever
  # named. The step is still the fact, and the build's own first error line is what §4a reads.
  cat > "$d/compile.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
> Task :app:compileMobileDebugKotlin FAILED
e: file:///home/x/repo/app/src/main/java/com/naviveylin/ui/Map.kt:42:13 unresolved reference: drawable
FAILURE: Build failed with an exception.
gate: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache — 21s
LOOP-GATE: tests=0 failures=0 errors=1 (./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache 21s) — failing: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
LOG
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/compile.log" 2>&1) \
    || fail "the reader refused a log whose step failed before a case ran: $out"
  assert_contains "$out" 'verdict: tests=0 failures=0 errors=1 — 1 failing step' "an error is attributed: $out"
  assert_contains "$out" 'step: ./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache' "the failed step: $out"
  assert_contains "$out" 'case: none — a step failed before a case reported' "no case is invented: $out"
  assert_contains "$out" 'error: e: file:///home/x/repo/app/src/main/java/com/naviveylin/ui/Map.kt:42:13 unresolved reference: drawable' \
    "the build's own error line, not the task that carried it: $out"
  assert_contains "$out" 'file:line: /home/x/repo/app/src/main/java/com/naviveylin/ui/Map.kt:42' \
    "its location, with the URL's scheme resolved: $out"
  assert_contains "$out" 'rerun: not derivable from this log' \
    "no rerun is invented for a step that named no test task: $out"
  return 0
}
case_gate_theBlockStaysInsideTheRecordedBound() {
  # files: tools/gate-attribute.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh
  local d out bound n
  d=$(scratch)
  cat > "$d/red.log" <<'LOG'
LOOP-GATE-PROFILE: tools/loop/loop.conf
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234
driver#aCaseThatBlocksIsEndedByItsOwnBound|   the case ended at its bound, status 124 (tools/loop/tests/loop-cases.sh:6690)
FAIL driver#aCaseThatBlocksIsEndedByItsOwnBound
loop-selftest: 1 of 190 cases failed
gate: tools/loop/tests/loop-selftest.sh --from-git abc1234 — 240s
LOOP-GATE: tests=190 failures=1 errors=0 (tools/loop/tests/loop-selftest.sh --from-git abc1234 240s) — failing: tools/loop/tests/loop-selftest.sh --from-git abc1234
LOG
  # The bound is the profile's, read here as well so the case holds the number the run holds (#660).
  bound=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_ENGINE/loop.conf" | tail -1)
  [ -n "$bound" ] || fail "the profile records no LOOP_TOOL_RESULT_MAX_CHARS"
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/red.log" 2>&1) \
    || fail "the reader refused the log: $out"
  n=$(printf '%s' "$out" | wc -c | tr -d ' ')
  [ "$n" -le "$bound" ] \
    || fail "the block is $n characters, above the recorded bound of $bound: $out"
  # …and a smaller bound is honoured per line rather than by losing a fact: the block that arrives cut in half, its
  # last line the rerun, would be the round this command exists to save.
  out=$(bash "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/red.log" --max-chars 200 2>&1) \
    || fail "the reader refused a bound of 200 characters: $out"
  n=$(printf '%s' "$out" | wc -c | tr -d ' ')
  [ "$n" -le 200 ] || fail "the block is $n characters under a bound of 200: $out"
  assert_eq "7" "$(printf '%s\n' "$out" | grep -c .)" "every fact keeps its own line at a smaller bound: $out"
  return 0
}
case_gate_theStepBoundIsClampedByTheCeilingTheCallerNamed() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf tools/loop/tests/loop-cases.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base log out status started elapsed
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=600\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that would outlast the ceiling: on the base the gate waits its 30 s and reads green.
  cat > "$d/suite.sh" <<'SUITE'
sleep 30
printf 'notes: all 1 cases passed\n'
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/gate.log"
  started=$(date +%s)
  ( cd "$p" && LOOP_CONF="$conf" LOOP_CALL_CEILING_SECONDS=2 timeout 120 bash "$LOOP_ENGINE/gate.sh" --base "$base" ) > "$log" 2>&1
  status=$?
  elapsed=$(( $(date +%s) - started ))
  out=$(cat "$log")
  [ "$status" -ne 124 ] || fail "the gate was still inside a step after 120 s: $out"
  assert_contains "$out" 'LOOP-GATE-STEP-BOUND: 2s per step' \
    "the clock in force is the caller's ceiling, on the console before the first step: $out"
  assert_contains "$out" 'the step overran its bound of 2s and was ended' "the overrun names the bound: $out"
  assert_contains "$out" 'LOOP-GATE: tests=0 failures=0 errors=1' "and the step is the gate's error, not a green log: $out"
  assert_eq "1" "$status" "a step the ceiling ended is a gate failure"
  [ "$elapsed" -lt 20 ] || fail "the gate outlived the ceiling its caller named: ${elapsed}s"
  return 0
}
case_gate_runsUnderTheWorktreeEnvironment() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf base out
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  # The engine's own configuration, not the copy the caller's environment may name — the run exports `LOOP_CONF`
  # from the project tree while the engine under test sits in the worktree (the same reason the measure cases do).
  fixture_conf "$conf"
  # The compiled gate's only job is to report what its own environment held — into a canary file, because the gate
  # keeps a suite's stdout to itself (it prints the summary line and the tally, not the output). The path stands
  # alone because a configuration value is *shell*: `KEY=word word` would run the second word while the file is
  # sourced, and read the rest of the owed list as its stdin.
  printf '#!/usr/bin/env bash\nprintf "%%s" "${LOOP_ENV_PROBE:-unset}" > "%s/canary"\n' "$d" > "$d/probe.sh"
  chmod +x "$d/probe.sh"
  {
    printf 'LOOP_GATE_COMPILED_CMD=%s/probe.sh\n' "$d"
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES=""\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  printf 'export LOOP_ENV_PROBE=%s\n' 'from-the-worktree' > "$p/.pi/loop-env.sh"

  printf 'fun main() {}\n' > "$p/Main.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a compiled change' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_eq "from-the-worktree" "$(cat "$d/canary" 2>/dev/null)" \
    "the gate itself runs under the worktree's recorded environment ($out)"

  # …and the same gate invoked from a subdirectory of that tree finds it too: the file belongs to the tree git
  # resolves, not to wherever the caller happened to stand.
  rm -f "$d/canary"
  out=$( cd "$p/tools" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_eq "from-the-worktree" "$(cat "$d/canary" 2>/dev/null)" \
    "a gate started below the tree root still runs under its environment ($out)"

  # …and a tree that carries no such file gates exactly as before: the file is an addition, never a requirement.
  rm -f "$p/.pi/loop-env.sh"
  rm -f "$d/canary"
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_eq "unset" "$(cat "$d/canary" 2>/dev/null)" "a tree without the file still gates ($out)"
}

case_gate_aGateEndedAtItsBoundEndsTheStepGroups() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf
  local d p conf base log out rc step i left
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    # The step's own bound is far past the cut this case takes: nothing inside the gate may end the step, so the only
    # thing that can end it is what the gate leaves behind when it goes.
    printf 'LOOP_GATE_STEP_MAX_SECONDS=120\n'
  } >> "$conf"
  # A step that starts a worker of its own and waits for it, recording the group `start_step` gave it (`set -m`) where
  # this case reads it: whether that worker outlives the gate is the whole question, and the step's own pid is the
  # group's.
  cat > "$d/suite.sh" <<'SUITE'
printf '%s\n' "$$" > "$STEP_PID"
sleep 987654 &
wait
SUITE
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  log="$d/cut-gate.log"
  # `timeout` is the shape `gate_the_kept_work` ends a gate with (`tools/loop/leftovers.sh`): it starts the gate in a
  # process group and signals that group, which is the signal that reaches the gate's shell and not the step's own
  # group. Five seconds is many times the time the gate needs to reach its first step; a host slow enough to miss it
  # fails below, on the record the step never wrote, rather than passing on nothing.
  ( cd "$p" && STEP_PID="$d/step.pid" LOOP_CONF="$conf" timeout 5 bash "$LOOP_ENGINE/gate.sh" --base "$base" ) \
    > "$log" 2>&1
  rc=$?
  out=$(cat "$log")
  assert_eq "124" "$rc" "the gate is ended at the bound this case holds it by, not by its own step's bound: $out"
  step=$(cat "$d/step.pid" 2>/dev/null || true)
  [ -n "$step" ] || fail "the gate never started the step, so this case proved nothing: $out"
  # The gate has returned by here, so whatever it did about its steps is done; three seconds of grace read a group a
  # fix is still ending rather than reporting the race as this case's own finding.
  for ((i = 0; i < 30; i++)); do
    left=$(loop_pids_under "$p")
    [ -z "$left" ] && break
    sleep 0.1
  done
  assert_eq "0" "$(loop_pids_under "$p" | grep -c . || true)" \
    "no process of the step outlives the gate that started it: $(loop_pids_under "$p" | tr '\n' ' ')"
  if kill -0 "$step" 2>/dev/null; then
    kill -s KILL -- -"$step" 2>/dev/null
    fail "the step's own shell $step outlived the gate, with the worker it started: a gate ended at its bound released its tally and its temp tree and left every step group it started running"
  fi
}
case_gate_aBaseThatMovedDuringTheGateIsStillMeasured() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base wt out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  cat > "$p/suite-one" <<'SUITE'
printf 'FAIL notes#aCaseThatWasRed\n'
printf 'notes: 1 of 2 cases failed\n'
exit 1
SUITE
  chmod +x "$p/suite-one"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  wt="$d/wt"
  git -C "$p" worktree add -q "$wt" -b item "$base" >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  printf 'a changed note\n' > "$wt/notes/a.md"
  git -C "$wt" add -A >/dev/null 2>&1 && git -C "$wt" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the item's worktree"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  # Neither tree stands at the base any more, which is the shape the item was filed for: `main` moved while the item
  # was worked, and the project's own worktree carries a note the run did not write. Before #1236 the measurement was
  # skipped here and the base's red stayed with the item — `#1170`'s gate, 2026-12-06.
  printf 'a scratch note\n' > "$p/notes/b.md"
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "0" "$rc" "the gate measures a base no tree stands at, and carries the red it found: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED-MEASURE:./suite-one' \
    "the gate goes to measure the base it cannot stand in: $out"
  assert_not_contains "$out" 'LOOP-GATE-BASERED-UNMEASURED:' \
    "and never reports the measurement as untaken: $out"
  assert_contains "$out" 'LOOP-GATE-BASERED:./suite-one:1' "it subtracts the pair the base carried: $out"
  assert_contains "$out" 'tests=2 failures=0 errors=0' "leaving a tally with no red of its own: $out"
  assert_eq "$base" "$(jq -r '.run.baseRedBase // ""' "$state")" \
    "the run's record names the commit the measurement was taken on: $(jq -c '.run' "$state")"
  assert_contains "$(jq -c '.run.baseRed' "$state")" 'notes#aCaseThatWasRed' \
    "and holds the case the base failed on: $(jq -c '.run.baseRed' "$state")"
  # The tree the measurement stood in is the gate's own leftover if it is left: a detached worktree per measurement
  # would accumulate in the state directory, and the next start would find trees it never made.
  [ ! -e "$(dirname "$state")/base-red-tree" ] ||
    fail "the detached worktree the measurement used was left behind: $(dirname "$state")/base-red-tree"
  return 0
}

case_gate_aBaseRedMeasurementIsNotPaidTwice() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base wt out rc tried
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  cat > "$p/suite-one" <<'SUITE'
printf 'FAIL notes#aCaseThatWasRed\n'
printf 'notes: 1 of 2 cases failed\n'
exit 1
SUITE
  chmod +x "$p/suite-one"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  wt="$d/wt"
  git -C "$p" worktree add -q "$wt" -b item "$base" >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  printf 'a changed note\n' > "$wt/notes/a.md"
  git -C "$wt" add -A >/dev/null 2>&1 && git -C "$wt" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the item's worktree"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  # The note a gate leaves **before** it measures (issue #1290): a measurement that overruns or is ended with its round
  # writes no answer, so without this the same run paid the same suite twice. It is seeded here as the overrun would
  # leave it, and the gate that follows must read it and measure nothing.
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" base-red-attempt --step './suite-one' --base "$base" ) \
    >/dev/null 2>&1 || fail "could not record the attempt in the run state"
  tried=$(jq -r '.run.baseRedTried["./suite-one"] // ""' "$state")
  assert_eq "$base" "$tried" "the attempt names the step and the base it was paid on"
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_contains "$out" 'LOOP-GATE-BASERED-PAID:./suite-one' \
    "the gate says the step was already paid for, by name: $out"
  case "$out" in
    *'LOOP-GATE-BASERED-MEASURE:./suite-one'*)
      fail "the gate measured a step this run had already paid for: $out" ;;
  esac
  # …and the red stays with the item, because no answer was recorded for it: the same reading the unmeasured arm gives.
  assert_eq "1" "$rc" "the gate counts the red it could not attribute: $rc"
  assert_eq "null" "$(jq -r '.run.baseRed // "null"' "$state")" \
    "and the record still holds no base state for the step: $(jq -c '.run.baseRed' "$state")"

  # …and the note is written by the gate that *does* measure (issue #1290): a fresh state, no seed, and the same red step
  # — the gate takes the measurement and leaves the note behind, which is what a round ended before the answer reads.
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not re-initialize the run state"
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$out" 'LOOP-GATE-BASERED-MEASURE:./suite-one' "a step this run has not paid for is measured: $out"
  # The measurement is kept for the **next** run (issue #1333): one file per (step, base), beside the state, because
  # `init` replaces `run.json` at every start and the saving is precisely that the next run does not pay again.
  cache="$(dirname "$state")/base-red-cache/._suite-one-$base.json"
  [ -s "$cache" ] || fail "the measurement was not kept for the next run: $(ls "$(dirname "$state")/base-red-cache" 2>/dev/null) — the gate said: $(printf '%s' "$out" | tail -4)"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close yes \
      --base "$base" ) >/dev/null 2>&1 || fail "could not re-initialize the run state for the next run"
  out=$( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  assert_contains "$out" 'LOOP-GATE-BASERED-CACHED:./suite-one' "the next run reads the measurement it kept: $out"
  case "$out" in
    *'LOOP-GATE-BASERED-MEASURE:./suite-one'*)
      fail "a base already measured was measured again: $out" ;;
  esac
  # A base that moved is a different base by construction — the commit is in the cache's own name — so a stale
  # entry cannot answer for a base nobody measured; the file the first half wrote is the whole proof.
  return 0
}

case_gate_aGateKilledDuringItsBaseRedMeasurementEndsTheMeasurement() {
  # files: tools/loop/gate.sh tools/loop/state.sh tools/loop/lib.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf state base wt out rc started calls i
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  state="$p/.pi/issue-loop/run.json"
  started="$d/measured"
  calls="$d/calls"
  : > "$calls"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./suite-one"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=120\n'
  } >> "$conf"
  # The step is fast on its first call — that is the gate's own run of it — and slow on its second, which is the base-red
  # measurement's: the marker is written by the *measurement*, so a case that waits for it is waiting for the right
  # process (issue #1302; the first two attempts read the step's own start and raced the wrong one).
  cat > "$p/suite-one" <<SUITE
printf 'x\n' >> '$calls'
if [ "\$(wc -l < '$calls')" -eq 1 ]; then
  printf 'FAIL notes#aCaseThatWasRed\n'
  printf 'notes: 1 of 2 cases failed\n'
  exit 1
fi
printf 'started\n' > '$started'
sleep 120
printf 'notes: all 1 cases passed\n'
SUITE
  chmod +x "$p/suite-one"
  mkdir -p "$p/notes"
  printf 'a note\n' > "$p/notes/a.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  wt="$d/wt"
  git -C "$p" worktree add -q "$wt" -b item "$base" >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  printf 'a changed note\n' > "$wt/notes/a.md"
  git -C "$wt" add -A >/dev/null 2>&1 && git -C "$wt" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the item's worktree"
  ( cd "$p" && LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/state.sh" init --items 1 --minutes 1 --review off --may-close no --base "$base" ) \
    >/dev/null 2>&1 || fail "could not initialize the run state"
  # The gate runs in the background so the case can end it the way a run that takes a signal does. A red step is what
  # makes the gate go and measure it: the tally this item's own tree leaves is green, so the carrier has to come from the
  # base — which is what `--base` + a red suite in that tree does.
  ( cd "$wt" && LOOP_CONF="$conf" LOOP_STATE_FILE="$state" bash "$LOOP_ENGINE/gate.sh" --base "$base" ) \
    >"$d/gate.log" 2>&1 &
  rc=$!
  for i in $(seq 1 300); do
    [ -f "$started" ] && break
    sleep 0.1
  done
  if [ ! -f "$started" ]; then
    kill -TERM "$rc" 2>/dev/null || true
    for pid in $(loop_pids_under "$wt" 2>/dev/null || true); do kill -TERM "$pid" 2>/dev/null || true; done
    fail "the gate never reached its measurement: $(tail -3 "$d/gate.log")"
  fi
  # …and the measurement is what the marker says it is: the gate is waiting on it, and it has no result yet.
  kill -TERM "$rc" 2>/dev/null || true
  wait "$rc" 2>/dev/null || true
  for i in $(seq 1 100); do
    [ -z "$(loop_pids_under "$wt" 2>/dev/null || true)" ] && break
    sleep 0.2
  done
  out=$(loop_pids_under "$wt" 2>/dev/null || true)
  [ -z "$out" ] || { for pid in $(loop_pids_under "$wt" 2>/dev/null || true); do kill -TERM "$pid" 2>/dev/null || true; done; fail "the gate's measurement outlived the gate: $out"; }
  return 0
}
case_gate_aCompiledPathAsksTheCommandItsTreeOwns() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf plan base
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  # The compiled step written the way the profile may now write it: one flavour's own source set first, and the `*` pair
  # every other compiled path falls through to (issue #945).
  {
    printf 'LOOP_GATE_COMPILED_PATTERNS="*/src/*"\n'
    printf 'LOOP_GATE_COMPILED_CMD="app/src/automotive/*|flavour-task;*|whole-tree-task"\n'
  } >> "$conf"

  mkdir -p "$p/app/src/automotive"
  printf '<manifest/>\n' > "$p/app/src/automotive/AndroidManifest.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'one flavour own tree' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" 'flavour-task' "a compiled path asks the task its own tree owns: $plan"
  assert_not_contains "$plan" 'whole-tree-task' "and not the build of every flavour: $plan"

  mkdir -p "$p/app/src/main"
  printf '<manifest/>\n' > "$p/app/src/main/AndroidManifest.xml"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the shared tree' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" 'whole-tree-task' "a tree no flavour owns falls through to the pair that claims it: $plan"
  assert_not_contains "$plan" 'flavour-task' "and asks nothing of the flavour it does not touch: $plan"
}
case_gate_theBaseRedOwesEveryCompiledCommand() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local d p conf plan base out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  fixture_conf "$conf"
  {
    printf 'LOOP_GATE_COMPILED_PATTERNS="*/src/*"\n'
    printf 'LOOP_GATE_COMPILED_CMD="app/src/automotive/*|printf flavour-task;*|printf whole-tree-task"\n'
  } >> "$conf"
  printf 'a compiled file\n' > "$p/Main.kt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'a compiled file' >/dev/null 2>&1
  base=$(git -C "$p" rev-parse HEAD~1)
  # The pre-flight owes every pair and not the delta's, so narrowed to the second pair's command it measures that one
  # rather than refusing it as a command no pair of the profile owes (issue #945).
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base-red --base "$base" --step 'printf whole-tree-task' 2>&1 )
  rc=$?
  assert_not_contains "$out" 'names a command no pair of this profile owes' \
    "the pre-flight owes every compiled command the profile names: $out"
  [ "$rc" -eq 0 ] || fail "the pre-flight narrowed to the second pair's command did not complete: rc=$rc $out"
}
case_gate_aStructuralCheckMeasuresTheMergeWithTheMovedBase() {
  # files: tools/loop/gate.sh tools/loop/lib.sh tools/loop/loop.conf
  local d p conf base wt out rc
  d=$(scratch); p=$(new_project)
  conf="$d/gate.conf"
  cp "$LOOP_CONF" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=""\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
    printf 'LOOP_GATE_FIRST_STEPS=""\n'
    printf 'LOOP_GATE_SUITES="notes/*|./check-pair"\n'
    printf 'LOOP_GATE_MERGED_STEPS="./check-pair"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    printf 'LOOP_GATE_POOL_JOBS=1\n'
    printf 'LOOP_GATE_STEP_MAX_SECONDS=30\n'
  } >> "$conf"
  cat > "$p/check-pair" <<'CHECK'
if [ "$(cat notes/source.txt)" = "$(cat notes/stated.txt)" ]; then
  printf 'notes: all 1 cases passed\n'
  exit 0
fi
printf 'FAIL notes#theTwoFilesAgree\n'
printf 'notes: 1 of 1 cases failed\n'
exit 1
CHECK
  chmod +x "$p/check-pair"
  mkdir -p "$p/notes"
  printf '9.1\n' > "$p/notes/source.txt"
  printf '9.1\n' > "$p/notes/stated.txt"
  printf 'the base note\n' > "$p/notes/note.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base' >/dev/null 2>&1 \
    || fail "could not commit the base in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD)
  wt="$d/wt"
  git -C "$p" worktree add -q "$wt" -b item "$base" >/dev/null 2>&1 \
    || fail "could not create the item's worktree"
  # The item changes a file its check's glob owns, and the base branch moves another file the same check compares:
  # the item tree is green, the merge the request will build is red.
  printf 'the item note\n' > "$wt/notes/note.md"
  printf '9.7\n' > "$p/notes/source.txt"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the base moved' >/dev/null 2>&1 \
    || fail "could not commit the moved base in the throwaway repository"
  out=$( cd "$wt" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --base "$base" 2>&1 )
  rc=$?
  assert_eq "1" "$rc" "the structural check is measured over the merge with the moved base, so the mismatch is red: $out"
  assert_contains "$out" 'LOOP-GATE-MERGE: ./check-pair' \
    "the gate says which step it measured over the merge: $out"
  assert_contains "$out" 'notes#theTwoFilesAgree' \
    "and the case the merged tree fails on is the gate's own failure: $out"
  case "$(git -C "$p" worktree list --porcelain)" in
    *merged-tree*) fail "the trial merge left its worktree behind: $(git -C "$p" worktree list --porcelain)" ;;
  esac
  return 0
}

case_gate_aPathNoGlobNamesIsRedNotGreen() {
  # files: tools/loop/gate.sh tools/loop/loop.conf tools/check-gate-coverage.sh tools/gate-coverage-allow.txt tools/tooling.json
  local d p conf cov allow out status plan base
  d=$(scratch); p=$(new_project)

  # The defect: a delta whose only touched path no glob of the profile names owes nothing, and the gate says so in
  # green. The profile's `*` pair is what makes that path owe the census instead.
  conf="$d/gate.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  printf 'a payload\n' > "$p/payload.bin"
  git -C "$p" add payload.bin >/dev/null 2>&1 || fail "could not add the payload"
  git -C "$p" commit -qm 'a payload' >/dev/null 2>&1 || fail "could not commit the payload"
  base=$(git -C "$p" rev-parse HEAD~1)
  plan=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/gate.sh" --plan --base "$base" 2>&1 )
  assert_contains "$plan" "bash tools/check-gate-coverage.sh" \
    "a path no glob names owes the census that names it: $plan"
  assert_not_contains "$plan" "nothing owed" \
    "and the plan is not the green empty verdict the defect printed: $plan"

  # The census itself, over a throwaway tree that holds one tracked path and nothing else: named by no glob, so red.
  cov="$d/tree"
  mkdir -p "$cov" && git -C "$cov" init -q
  printf 'a note\n' > "$cov/notes.md"
  git -C "$cov" add -A >/dev/null 2>&1 && git -C "$cov" -c user.name=selftest -c user.email=selftest@example.invalid \
    commit -qm 'a note' >/dev/null 2>&1 \
    || fail "could not commit the throwaway tree"
  conf="$d/cov.conf"
  printf 'LOOP_GATE_SUITES="notes/*|true"\n' > "$conf"
  allow="$d/allow.txt"
  : > "$allow"
  out=$( cd "$cov" && LOOP_CONF="$conf" LOOP_GATE_COVERAGE_ALLOW="$allow" \
         bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" 2>&1 ); status=$?
  assert_eq 1 "$status" "a tracked path no glob names is red: $out"
  assert_contains "$out" "LOOP-GATE-COVERAGE-UNNAMED: notes.md" "and the census prints it: $out"
  assert_contains "$out" "unnamed=1" "and counts it: $out"

  # A path the index holds and the tree does not is a deletion, and a deletion owes no step (#1823): without this the
  # census reddens every change that removes a file, and it is why the root residue was allowlisted instead of deleted.
  rm -f "$cov/notes.md"; : > "$allow"
  out=$( cd "$cov" && LOOP_CONF="$conf" LOOP_GATE_COVERAGE_ALLOW="$allow" \
         bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" 2>&1 ); status=$?
  assert_eq 0 "$status" "a tracked path the tree no longer holds owes no step: $out"
  assert_not_contains "$out" "LOOP-GATE-COVERAGE-UNNAMED" "and the census names no path: $out"
  assert_contains "$out" "tracked=0" "and counts no member of the set it measured: $out"
  printf 'a note\n' > "$cov/notes.md"

  # ...and the same path carried by a row that states its reason is green.
  printf 'notes.md|a note no step of this gate reads\n' > "$allow"
  out=$( cd "$cov" && LOOP_CONF="$conf" LOOP_GATE_COVERAGE_ALLOW="$allow" \
         bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" 2>&1 ); status=$?
  assert_eq 0 "$status" "an allowlisted path is not a finding: $out"
  assert_not_contains "$out" "LOOP-GATE-COVERAGE-UNNAMED" "and the census names no path: $out"
  assert_contains "$out" "allowlisted=1" "and it is counted as allowlisted: $out"
  assert_contains "$out" "unnamed=0" "leaving nothing unnamed: $out"

  # A row with no reason is refused rather than read as a decision.
  printf 'notes.md|\n' > "$allow"
  out=$( cd "$cov" && LOOP_CONF="$conf" LOOP_GATE_COVERAGE_ALLOW="$allow" \
         bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" 2>&1 ); status=$?
  assert_eq 2 "$status" "a row with no reason is refused, not counted: $out"
  assert_contains "$out" "LOOP-GATE-COVERAGE-REFUSED" "and the refusal names itself: $out"
  assert_contains "$out" "notes.md|" "and the refusal names the row: $out"

  # A row that names no path is refused too.
  printf '|a reason\n' > "$allow"
  out=$( cd "$cov" && LOOP_CONF="$conf" LOOP_GATE_COVERAGE_ALLOW="$allow" \
         bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" 2>&1 ); status=$?
  assert_eq 2 "$status" "a row with no path is refused, not counted: $out"
  assert_contains "$out" "LOOP-GATE-COVERAGE-REFUSED" "and the refusal names itself: $out"
  assert_contains "$out" "names no path" "and the refusal names the row's fault: $out"

  # A missing allowlist is refused the same way, and not read as an empty one.
  out=$( cd "$cov" && LOOP_CONF="$conf" LOOP_GATE_COVERAGE_ALLOW="$d/absent.txt" \
         bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" 2>&1 ); status=$?
  assert_eq 2 "$status" "an absent allowlist is refused: $out"
  assert_contains "$out" "$d/absent.txt" "and the refusal names the file: $out"
}
case_gate_theAllowlistHidesNoRootResidue() {
  # files: tools/check-gate-coverage.sh tools/gate-coverage-allow.txt
  local allow tracked status
  allow="$LOOP_PROJECT_ROOT/tools/gate-coverage-allow.txt"
  # A row for a root scratch shape is not a decision about a tree the gate does not measure: it is the suppression this
  # rule exists to refuse (issue #1823). The evidence a closure cites lives under the change, never at the repository root.
  assert_eq "0" "$(grep -c '^evidence/\*\*|' "$allow" || true)" \
    "no family row allowlists the repository root's evidence tree"
  assert_eq "0" "$(grep -c '^gate-run\.log|' "$allow" || true)" "nor the root gate log"
  assert_eq "0" "$(grep -cE '^\.[a-z0-9_-]+\.(out|txt)\|' "$allow" || true)" "nor a root dot-scratch name"
  # …and the tracked set carries none of the three shapes either, so the narrowing above is not the only thing holding.
  # A path the index holds and the tree does not is a deletion the run has not committed yet, so it is read the way the
  # census reads it (tools/check-gate-coverage.sh).
  tracked=$(git -C "$LOOP_PROJECT_ROOT" ls-files | while IFS= read -r f; do
    [ -e "$LOOP_PROJECT_ROOT/$f" ] && printf '%s\n' "$f"
  done)
  assert_eq "0" "$(printf '%s\n' "$tracked" | grep -cE '^(evidence/|gate-run\.log$|\.[a-z0-9_-]+\.(out|txt)$)' || true)" \
    "and the tree tracks no root scratch shape itself"
  # The census over that tracked set is green: the row that used to hide the root also hid it from this check.
  status=0
  ( cd "$LOOP_PROJECT_ROOT" && bash "$LOOP_PROJECT_ROOT/tools/check-gate-coverage.sh" >/dev/null 2>&1 ) || status=$?
  assert_eq "0" "$status" "the coverage census of the tracked set is green"
}
