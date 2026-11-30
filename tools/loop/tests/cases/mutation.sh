#!/usr/bin/env bash
# The `mutation#` cases — bodies only (issue #1130). the mutation record runner.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

# A declared mutation record quotes one line of one engine file, and nothing compared the two until issue #264:
# `9.9` and `12.2` had quoted `run.sh`'s child-start line as #227 wrote it before that line was given the child's
# own completion record, so both records reported `MUTATION-DID-NOT-APPLY` and the two invariants they own — the
# single agent-command indirection, the child started in the project — were asserted by nothing. The check reads
# the set the engine declares and the files that set names. It runs no case, which is what lets the gate owe it.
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
# …and the check has to be able to fail, on the shape the defect had: a record whose expression names no line of
# the file it is pointed at mutates less than it declares, and `RED` for a partly applied mutation is the silent
# half of the same lie. The stale record is built in a throwaway copy of the set, so no case edits the project's
# own records.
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
# The file-set leg costs what the file it scopes by owns, and #235's bound was pointed at the file the declaration
# gives nearly all of: `tools/loop/state.sh` owns 39 of the 401 declared records and the harness runs each record
# twice, so the leg spent its own `timeout 900` before the selection finished and reported a red step on every delta —
# including one that touches nothing the leg reads (issue #934). The pick is held to the declaration here rather than
# trusted, so a record that moves off the scoped file reds this case and names the file the leg is to be pointed at,
# instead of rotting into a leg that spends its bound again.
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
  assert_eq "$cheapest" "$scoped" \
    "the file-set leg scopes by the file the declaration gives fewest records to (at least two of them) — $scoped owns $scoped_count of them"
  return 0
}
