#!/usr/bin/env bash
# The cases of group `mutation`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'mutation#everyDeclaredRecordApplies'
  printf '%s\n' 'mutation#aStaleRecordIsNamed'
  printf '%s\n' 'mutation#aSetOverItsBudgetIsRefused'
  printf '%s\n' 'mutation#theFileSetLegScopesByTheCheapestFile'
  printf '%s\n' 'mutation#theLiveEngineIsNeverTheTarget'
}

case_mutation_everyDeclaredRecordApplies() {
  # files: tools/loop/tests/loop-mutations.sh
  local declared out status
  declared=$(sed -n '/^MUTATIONS=(/,/^)/p' "$LOOP_ENGINE/tests/loop-mutations.sh" | grep -c "^  '")
  [ "$declared" -gt 0 ] || fail "could not read the declared set out of $LOOP_ENGINE/tests/loop-mutations.sh"
  out=$(bash "$LOOP_ENGINE/tests/loop-mutations.sh" --check --engine "$LOOP_ENGINE" 2>&1)
  status=$?
  assert_eq "0" "$status" "every declared record applies to the file it names — the check printed: $out"
  assert_not_contains "$out" "MUTATION-PATTERN-STALE" "no record of the set is stale: $out"
  assert_contains "$out" "all $declared cases passed" "and the count is the set the harness declares: $out"
  return 0
}
case_mutation_aSetOverItsBudgetIsRefused() {
  # files: tools/loop/tests/loop-mutations.sh
  # Issue #1324: `case_timeout` bounds a case and nothing bounded the run, so a child that asked for the records of two
  # engine files sat 57 minutes inside one call on 2026-12-12 while its item's clock drained. The selection is projected
  # before anything is applied and refused when it does not fit.
  local d harness out status log
  d=$(scratch)
  harness="$d/loop-mutations.sh"
  cp "$LOOP_ENGINE/tests/loop-mutations.sh" "$harness" || fail "could not copy the mutation set"
  log="$d/out.log"
  # The engine is a **copy**, never the live tree (issue #1504). This case applies a record, and `apply_mutation` is
  # `sed -i` on the file the record names — against `$LOOP_ENGINE` that tears the file under every sibling the pool
  # runs beside this case, which is the flake whose signature was `state.sh: line 1765: unexpected EOF while looking
  # for matching ",` and a `Datei oder Verzeichnis nicht gefunden` for a case file. Alone it was green because nothing
  # read the file in that window; in the pool the failing set was whichever case landed in it. The layout is the one
  # `tools/loop/tests/loop-mutations-selftest.sh` builds (`loop` with `issues` and `gate-attribute.sh` beside it).
  engine="$d/engine/tools/loop"
  mkdir -p "$d/engine/tools"
  cp -a "$LOOP_ENGINE" "$engine" || fail "could not copy the engine"
  ln -s "$LOOP_PROJECT_ROOT/tools/issues" "$d/engine/tools/issues"
  ln -s "$LOOP_PROJECT_ROOT/tools/gate-attribute.sh" "$d/engine/tools/gate-attribute.sh"
  TMPDIR="$d" bash "$harness" --files "tools/loop/evidence.sh tools/loop/run.sh" --budget 60 --engine "$engine" \
    > "$log" 2>&1
  status=$?
  out=$(cat "$log")
  assert_eq "3" "$status" "a selection past its budget is a refusal, not a red and not a green: $out"
  assert_contains "$out" "MUTATION-BUDGET:" "and it names the ceiling it compared against: $out"
  assert_not_contains "$out" "RED" "no record is applied: $out"
  # …and a selection that fits runs: the same runner, a budget the same selection can meet, and the records go through.
  TMPDIR="$d" bash "$harness" --only "$(grep -oE "^  '[0-9]+\.[0-9]+@" "$harness" | head -1 | tr -d "'@" )" --budget 900 \
    --engine "$engine" > "$log" 2>&1
  status=$?
  out=$(cat "$log")
  [ "$status" -ne 3 ] || fail "a selection inside its budget was refused: $out"
  assert_not_contains "$out" "MUTATION-BUDGET:" "and no refusal is printed for it: $out"
}
case_mutation_aStaleRecordIsNamed() {
  # files: tools/loop/tests/loop-mutations.sh
  local d harness at label file out status
  d=$(scratch)
  harness="$d/loop-mutations.sh"
  cp "$LOOP_ENGINE/tests/loop-mutations.sh" "$harness" || fail "could not copy the mutation set"
  # The first record of the declared set, read from the set rather than spelled here: a record that is renumbered
  # moves this case with it instead of turning it red for a reason nobody is looking for.
  at=$(grep -n '^MUTATIONS=(' "$harness" | cut -d: -f1)
  at=$((at + 1))
  label=$(sed -n "${at}s/^  '\([^@]*\)@.*/\1/p" "$harness")
  file=$(sed -n "${at}s/^  '[^@]*@[^@]*@\([^@]*\)@.*/\1/p" "$harness")
  [ -n "$label" ] && [ -n "$file" ] || fail "could not read the first record of the declared set"
  # One more expression, naming a line the file does not have: the record now applies only in part.
  sed -i "${at}s#'\$#;;s|^a line this file does not have\$|  mutation|'#" "$harness" || fail "could not stale the record"
  out=$(TMPDIR="$d" bash "$harness" --check --only "$label" --engine "$LOOP_ENGINE" 2>&1)
  status=$?
  assert_eq "1" "$status" "a record whose expression names no line fails the check: $out"
  assert_contains "$out" "MUTATION-PATTERN-STALE $label" "and the record is named by its own label: $out"
  case "$out" in
    *"MUTATION-PATTERN-STALE $label"*"$file"*) ;;
    *) fail "the stale record's file should be named with it: $out" ;;
  esac
  return 0
}
case_mutation_theFileSetLegScopesByTheCheapestFile() {
  # files: tools/loop/tests/loop-mutations-selftest.sh tools/loop/tests/loop-mutations.sh
  local selftest scoped counts cheapest scoped_count
  selftest="$LOOP_ENGINE/tests/loop-mutations-selftest.sh"
  scoped=$(sed -n 's/^scoped_file="\([^"]*\)"$/\1/p' "$selftest")
  [ -n "$scoped" ] || fail "could not read the file-set leg's scoped file out of $selftest"
  # The declaration, counted per file it names by the same `@`-separated fields the leg derives its own set from. Only
  # a file that owns at least two is a candidate — a set of one is no set — and a tie goes to the path that sorts
  # first, so the answer is the same on every run.
  counts=$(sed -n '/^MUTATIONS=(/,/^)/p' "$LOOP_ENGINE/tests/loop-mutations.sh" |
    awk -F'@' 'NF >= 6 && $3 != "" { c[$3]++ } END { for (f in c) if (c[f] >= 2) printf "%d %s\n", c[f], f }' |
    sort -n -k1,1 -k2,2)
  cheapest=$(printf '%s\n' "$counts" | head -1 | cut -d' ' -f2)
  [ -n "$cheapest" ] || fail "could not read the declared set's per-file counts out of $LOOP_ENGINE/tests/loop-mutations.sh"
  scoped_count=$(printf '%s\n' "$counts" | awk -v f="$scoped" '$2 == f { print $1 }')
  [ -n "$scoped_count" ] || fail "the file-set leg scopes by $scoped, which the declared set gives no two records to — the cheapest file that owns at least two is $cheapest"
  # …and the rule is the *count*, not the path: several files can carry the fewest records, and which of them the leg
  # names is the leg own business (a change that adds a file ties the cheapest and moves the sort — issue #1133).
  cheapest_count=$(printf '%s\n' "$counts" | head -1 | cut -d' ' -f1)
  assert_eq "$cheapest_count" "$scoped_count" \
    "the file-set leg scopes by a file the declaration gives the fewest records to (at least two of them) — $scoped owns $scoped_count"
  return 0
}
case_mutation_theLiveEngineIsNeverTheTarget() {
  # files: tools/loop/tests/cases/
  # No case aims the mutation harness at the live engine (issue #1504). `mutation#aSetOverItsBudgetIsRefused` ran the
  # harness in apply mode against `$LOOP_ENGINE`, and `apply_mutation` is `sed -i` on the file the record names — so a
  # sibling case that read or executed that file in the window saw it torn and failed, while every name passed alone.
  # `--check` reads the records and writes nothing, so it is the only invocation that may name the live engine; the
  # bracket in the pattern keeps this line from matching itself.
  local dir f hits=""
  dir="$LOOP_ENGINE/tests/cases"
  for f in "$dir"/*.sh; do
    hits="$hits$(grep -HnE -- '--engine "\$LOOP_EN[G]INE"' "$f" 2>/dev/null | grep -v -- '--check')"
  done
  [ -z "$hits" ] || fail "a case aims the mutation harness at the live engine without --check, so it can tear a file a sibling reads: $hits"
  return 0
}
