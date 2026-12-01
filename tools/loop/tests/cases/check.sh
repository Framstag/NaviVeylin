#!/usr/bin/env bash
# The cases of group `check`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'check#aRouteSectionResolvesAgainstItsDocument'
}

case_check_aRouteSectionResolvesAgainstItsDocument() {
  # files: tools/loop/ tools/loop/evidence-check.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out code route
  p=$(new_project)
  mkdir -p "$p/guidelines" "$p/src/module" "$p/build/test-results" "$p/openspec/changes/demo" "$p/tools/loop"
  printf '| § | issue |\n|---|---|\n| 12 | #7 |\n' > "$p/table.md"
  # A document's own sections are the ids its `## ` headings carry, in both shapes this project writes: `## 1. …`
  # is §1 and `## §2a Agent iteration protocol` is §2a.
  printf '# Backlog\n\n## 1. The queue\n\nthe text of 1\n\n## §2a Agent iteration protocol\n\nthe text of 2a\n' > "$p/guidelines/Backlog.md"
  printf 'fun main() = Unit\n' > "$p/src/module/Foo.kt"
  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\nLOOP_GUIDELINE_DIR="guidelines"\nLOOP_EVIDENCE_ROUTE="warn"\n' > "$p/tools/loop/loop.conf"

  printf -- '- Related: §12 is settled\n- LOOP-ROUTE: guidelines/Backlog.md §2a\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a route naming a section its document carries passes: $out"
  assert_contains "$out" "1 of 1 route line(s) resolved" "C6 counts the route it resolved"

  # The false pointer the item existed for: a § the document does not have was filed, reviewed and archived as a route.
  printf -- '- Related: §12 is settled\n- LOOP-ROUTE: guidelines/Backlog.md §99\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "a § the document does not have is refused: $out"
  assert_contains "$out" "its sections are: §1 §2a" "the refusal names the sections the document carries"

  # The other heading shape: `## 1. The queue` carries no § in its own text, and it resolves too.
  printf -- '- Related: §12 is settled\n- LOOP-ROUTE: guidelines/Backlog.md §1\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a route naming a dotted section resolves: $out"

  # A paragraph that quotes the form is prose about the line and not the line, and reading it as one would refuse
  # every change that documents its own convention.
  printf -- '- Related: §12 is settled\n- The report block carries `LOOP-ROUTE: guidelines/Backlog.md §99` and Phase A says where it goes\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a paragraph quoting the form is not a route line: $out"
  case "$out" in *"§99 does not resolve"*) fail "a quoted form was read as a route line: $out";; esac

  # The WARN arm: the first run after the rule lands works items whose reports were written before it, so the line
  # is owed from then on rather than demanded retroactively.
  printf -- '- Related: §12 is settled\n' > "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a report with no route line warns rather than failing: $out"
  assert_contains "$out" "WARN C6" "the missing route is the warning the first run reads"

  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\nLOOP_GUIDELINE_DIR="guidelines"\nLOOP_EVIDENCE_ROUTE="fail"\n' > "$p/tools/loop/loop.conf"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "the same report fails once the project reads the route as required: $out"
  assert_contains "$out" "FAIL C6 no LOOP-ROUTE" "the arm the project switches is the one the message names"
}
