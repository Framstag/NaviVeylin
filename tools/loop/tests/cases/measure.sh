#!/usr/bin/env bash
# The cases of group `measure`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'measure#namesTheOwedChecksInOneBlock'
  printf '%s\n' 'measure#printsTheNumbersTheReviewerAsksFor'
  printf '%s\n' 'measure#refusesToGuessWhichChangeItMeasures'
  printf '%s\n' 'measure#saysHowManyTalliesItWithheld'
  printf '%s\n' 'measure#printsTheSuiteCountAndTheGateTiming'
}

case_measure_namesTheOwedChecksInOneBlock() {
  # files: tools/loop/ tools/pi-child-events.sh tools/tooling.json
  local d p conf base out canary
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  # The engine's own configuration, not the copy the caller's environment may name: the run exports
  # `LOOP_CONF` from the project tree while the engine under test sits in the worktree.
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  canary="$d/ran"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES="notes/*|bash %s/notes-check;tools/*|tools-check"\n' "$d"
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  # A suite that would leave a mark if anything ran it: the block names the check, it does not execute it.
  printf '#!/usr/bin/env bash\n: > %s\nprintf "notes: all 1 cases passed\\n"\n' "$canary" > "$d/notes-check"
  chmod +x "$d/notes-check"

  mkdir -p "$p/notes" "$p/tools/loop"
  printf 'a note\n' > "$p/notes/a.md"
  printf '# a tool\n' > "$p/tools/loop/tool.sh"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'the change' >/dev/null 2>&1 \
    || fail "could not commit the change in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  # one block: every line it prints is part of it, so a stray command's output would be visible as one
  assert_eq "0" "$(printf '%s\n' "$out" | grep -vc '^LOOP-MEASURE' || true)" "the block is the whole output: $out"
  assert_contains "$out" "notes-check" "the check the notes delta owes is named"
  assert_contains "$out" "tools-check" "the check the tools delta owes is named"
  assert_contains "$out" "notes/a.md" "and the path that owes the first one"
  assert_contains "$out" "paths=2 " "the pathspec the block answers for is counted"
  assert_contains "$out" "LOOP-MEASURE-END" "the block says where it ends"
  [ ! -e "$canary" ] || fail "the measuring command ran a check — it names what is owed, the gate runs it once"
  return 0
}
case_measure_printsTheNumbersTheReviewerAsksFor() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/fixtures/scenarios/ tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out change
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_COMPILED_CMD=compiled-gate\n'
    printf 'LOOP_GATE_COMPILED_PATTERNS="*.kt"\n'
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  mkdir -p "$d/tally" "$d/evidence"
  printf '<?xml version="1.0"?>\n<testsuite name="g" tests="7" failures="0"></testsuite>\n' > "$d/tally/g.xml"
  printf '<?xml version="1.0"?>\n<testsuite name="r" tests="2" failures="1"></testsuite>\n' > "$d/evidence/red.xml"

  change="$p/openspec/changes/fix-demo"
  mkdir -p "$change/specs/demo" "$change/evidence"
  cp "$d/evidence/red.xml" "$change/evidence/red.xml"
  printf 'surface: 1 case added — grep -l demo tools/loop/tests/loop-cases.sh\n' > "$change/proposal.md"
  {
    printf '## ADDED Requirements\n\n### Requirement: A demo\n\n'
    printf '#### Scenario: One\n\n- **Case**: `demo#one`\n\n'
    printf '#### Scenario: Two\n\n- **Case**: `demo#two`\n'
  } > "$change/specs/demo/spec.md"
  # …and a third scenario that names no case: the block counts it instead of a reviewer adding it up.
  printf '#### Scenario: Three\n\n- **WHEN** nothing\n' >> "$change/specs/demo/spec.md"

  base=$(git -C "$p" rev-parse HEAD)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_contains "$out" "scenarios=3 cases=2 unnamed=1" "the delta's scenarios are counted against the cases they name"
  assert_contains "$out" "tests=7 failures=0" "the gate's own tally is carried"
  assert_contains "$out" "tests=2 failures=1" "and the red tally the change's evidence carries"
  assert_contains "$out" "surface: 1 case added" "the proposal's surface record is quoted, not re-derived"
  return 0
}
case_measure_refusesToGuessWhichChangeItMeasures() {
  # files: tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  mkdir -p "$p/openspec/changes/fix-one/specs/demo" "$p/openspec/changes/fix-two/specs/demo"
  printf '#### Scenario: One\n\n- **Case**: `demo#one`\n' > "$p/openspec/changes/fix-one/specs/demo/spec.md"
  {
    printf '#### Scenario: Two\n\n- **Case**: `demo#two`\n\n'
    printf '#### Scenario: Three\n\n- **WHEN** nothing\n'
  } > "$p/openspec/changes/fix-two/specs/demo/spec.md"
  git -C "$p" add -A >/dev/null 2>&1 && git -C "$p" commit -qm 'two open changes' >/dev/null 2>&1 \
    || fail "could not commit the two changes in the throwaway repository"
  base=$(git -C "$p" rev-parse HEAD~1)

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_contains "$out" "ambiguous" "two open changes are named as ambiguous, not guessed between: $out"
  assert_contains "$out" "fix-one" "and both are named: $out"
  assert_contains "$out" "fix-two" "and the second of them too: $out"
  assert_not_contains "$out" "scenarios=" "no change's numbers are reported for a change the block could not pick"

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" --change fix-one 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded with --change: $out"
  assert_contains "$out" "scenarios=1 cases=1 unnamed=0" "the name the worker passed is the change it measured: $out"
  assert_contains "$out" "LOOP-MEASURE-CHANGE fix-one" "and the block says which one it measured: $out"

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" --change fix-nope 2>&1 )
  assert_eq "0" "$?" "a name that resolves nowhere still prints a block: $out"
  assert_contains "$out" "not-found" "and it is named rather than read as 'no change': $out"
  return 0
}
case_measure_saysHowManyTalliesItWithheld() {
  # files: tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf base out i
  d=$(scratch); p=$(new_project)
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  } >> "$conf"
  mkdir -p "$d/tally"
  for i in $(seq 1 25); do
    printf '<?xml version="1.0"?>\n<testsuite name="s%s" tests="3" failures="0"></testsuite>\n' "$i" \
      > "$d/tally/s$i.xml"
  done
  base=$(git -C "$p" rev-parse HEAD)
  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_eq "20" "$(printf '%s\n' "$out" | grep -c '^LOOP-MEASURE-TALLY ' || true)" \
    "the block lists at most twenty tallies per directory: $out"
  assert_contains "$out" "LOOP-MEASURE-TALLY-MORE" "and says that it withheld some: $out"
  assert_contains "$out" "5 of 25" "with the number withheld against the number it found: $out"
  return 0
}
case_measure_printsTheSuiteCountAndTheGateTiming() {
  # files: tools/loop/loop.conf tools/loop/measure.sh tools/pi-child-events.sh tools/tooling.json
  local d p conf conf2 base out
  d=$(scratch); p=$(new_project)
  printf 'state#one\nstate#two\nstate#three\n' > "$d/cases.sh"
  conf="$d/measure.conf"
  cp "$LOOP_ENGINE/loop.conf" "$conf" || fail "could not copy the loop configuration"
  {
    printf 'LOOP_GATE_SUITES="notes/*|notes-check"\n'
    printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
    # The profile's case-listing command: the count is this command's output, and the block names the command
    # beside it so the number is reproducible rather than a count taken by hand.
    printf 'LOOP_SUITE_CASES_CMD="cat %s/cases.sh"\n' "$d"
  } >> "$conf"
  mkdir -p "$d/tally"
  printf '<?xml version="1.0"?>\n<testsuite name="s1" tests="4" failures="0" errors="0" time="7"></testsuite>\n' > "$d/tally/s1.xml"
  printf '<?xml version="1.0"?>\n<testsuite name="s2" tests="3" failures="0" errors="0" time="5"></testsuite>\n' > "$d/tally/s2.xml"
  base=$(git -C "$p" rev-parse HEAD)

  out=$( cd "$p" && LOOP_CONF="$conf" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded: $out"
  assert_contains "$out" "LOOP-MEASURE-SUITE cases=3" "the declared case count is carried: $out"
  assert_contains "$out" "cmd=cat $d/cases.sh" "with the command that printed it, so the number is reproducible"
  assert_contains "$out" "LOOP-MEASURE-GATE seconds=12 suites=2" \
    "and the gate's own timing is summed from the tallies it wrote: $out"
  assert_contains "$out" "time=7s" "a tally line carries its own measured wall clock: $out"

  # A profile that names no case-listing command: the block says so instead of omitting the line, which a reader
  # would take for a count of zero.
  conf2="$d/none.conf"
  sed '/^LOOP_SUITE_CASES_CMD=/d' "$LOOP_ENGINE/loop.conf" > "$conf2"
  grep -q '^LOOP_SUITE_CASES_CMD=' "$conf2" && fail "this case could not strip the case-listing command from the profile"
  printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d" >> "$conf2"
  out=$( cd "$p" && LOOP_CONF="$conf2" bash "$LOOP_ENGINE/measure.sh" --base "$base" 2>&1 )
  assert_eq "0" "$?" "the measuring command succeeded without the key: $out"
  assert_contains "$out" "LOOP-MEASURE-SUITE cases=-" "a profile with no case-listing command is named, not silent: $out"
  assert_contains "$out" "no case-listing command" "and the absence is spelled out: $out"
  return 0
}
