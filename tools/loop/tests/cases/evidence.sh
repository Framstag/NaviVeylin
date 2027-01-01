#!/usr/bin/env bash
# The cases of group `evidence`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'evidence#scansWhatTheProfileNames'
  printf '%s\n' 'evidence#aCutAtTheCapKeepsEveryWholeLine'
  printf '%s\n' 'evidence#aStaleCitationIsRefused'
}

case_evidence_scansWhatTheProfileNames() {
  # files: tools/loop/ tools/loop/evidence-check.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out code
  p=$(new_project)
  mkdir -p "$p/src/module" "$p/build/test-results" "$p/openspec/changes/demo" "$p/tools/loop"
  printf '| § | issue |\n|---|---|\n| 12 | #7 |\n' > "$p/table.md"
  printf -- '- Related: §12 is settled\n' > "$p/openspec/changes/demo/proposal.md"
  printf 'fun main() = Unit\n' > "$p/src/module/Foo.kt"
  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\n' > "$p/tools/loop/loop.conf"

  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a clean tree whose configuration names its own scan root passes: $out"

  printf '// REVERT-CHECK MUTATION (task 1)\n' >> "$p/src/module/Foo.kt"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "a marker under the configured path is reported: $out"
  assert_contains "$out" "src/module/Foo.kt" "the report names the file the marker sits in"

  printf 'LOOP_EVIDENCE_SCAN_PATHS=""\nLOOP_EVIDENCE_XML_DIR="build/test-results"\n' > "$p/tools/loop/loop.conf"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 2 "$code" "a configuration that names no scan root is refused instead of scanning nothing: $out"
}
case_evidence_aCutAtTheCapKeepsEveryWholeLine() {
  # files: tools/loop/ tools/loop/tests/fixtures/ tools/pi-child-events.sh tools/tooling.json
  local p probe findings out
  p=$(new_project)
  findings=$(printf 'BLOCKING: one\nNOTE: two\nBLOCKING: three')
  # The cut is driven through `tools/loop/evidence.sh` itself: a copy of the cutter would prove nothing about the
  # cutter, so the case writes the throwaway project a script that sources the engine and calls it.
  probe="$p/findings-cut.sh"
  cat > "$probe" <<EOF
#!/usr/bin/env bash
set -uo pipefail

# The declared set and the arm table are the suite's index, in its own file (issue #1108): the two regions a
# case-adding change must read to add or select a case, kept out of the file that holds every case body.
. "${BASH_SOURCE[0]%/*}/loop-case-index.sh"
here="\$LOOP_ENGINE"
source "\$here/evidence.sh"
review_findings_part "\$1" "\$2" "\$3"
EOF

  # A cap that lands on the boundary ends the second finding line exactly: that line is whole, so it is kept, and the
  # finding after it is the one the marker accounts for.
  out=$( bash "$probe" 24 pre-gate-review.md "$findings" )
  assert_contains "$out" "BLOCKING: one" "the first whole line inside the cap is quoted"
  assert_contains "$out" "NOTE: two" "and the whole line the cap ends — the line a cap on a boundary dropped"
  assert_eq 0 "$(printf '%s\n' "$out" | grep -c 'BLOCKING: three' || true)" \
    "the finding past the cap is left to the marker, which accounts for it"
  assert_contains "$out" "2 of the 3" "the marker says how many of the report's finding lines the quote carries"

  # A cap inside a line keeps every whole line before it and hands no fragment of the line it cut.
  out=$( bash "$probe" 18 pre-gate-review.md "$findings" )
  assert_contains "$out" "BLOCKING: one" "a cap inside a line keeps the whole lines before it"
  assert_eq 0 "$(printf '%s\n' "$out" | grep -c '^NOT$' || true)" \
    "the fragment the cap left is not handed as a line of the reading"
  assert_contains "$out" "1 of the 3" "and the marker counts the one finding line the quote carries"
  assert_contains "$out" "pre-gate-review.md" "the marker names the report the whole of the findings stands in"
}
case_evidence_aStaleCitationIsRefused() {
  # files: tools/loop/ tools/loop/evidence-check.sh tools/loop/loop.conf tools/pi-child-events.sh tools/tooling.json
  local p out code
  p=$(new_project)
  mkdir -p "$p/src/module" "$p/build/test-results" "$p/openspec/changes/demo" "$p/tools/loop"
  printf '| § | issue |\n|---|---|\n| 12 | #7 |\n' > "$p/table.md"
  printf 'fun a() = 1\nfun b() = 2\nfun c() = 3\n' > "$p/src/module/Foo.kt"
  printf 'LOOP_EVIDENCE_SCAN_PATHS="src/module"\nLOOP_EVIDENCE_XML_DIR="build/test-results"\n' > "$p/tools/loop/loop.conf"
  printf -- '- Files: `src/module/Foo.kt:2`\n' > "$p/openspec/changes/demo/proposal.md"
  git -C "$p" add -A >/dev/null 2>&1
  git -C "$p" commit -q -m "the tree the citation quotes" >/dev/null 2>&1 || fail "could not commit the fixture"

  # The artifact that carries the citation is at least as new as the commit it quotes, which is every citation a
  # live change writes: green.
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 0 "$code" "a citation at least as new as its path's last commit passes: $out"
  assert_contains "$out" "ok   C7 freshness: 1 citations dated, 0 stale" "and C7 is the check that dated it"

  # The same citation, written before that commit: its line 2 still resolves, so C5 stays green and only the date
  # refuses it — the failure a growing file hides from a line-count check (issue #1361).
  touch -t 200001010000 "$p/openspec/changes/demo/proposal.md"
  out=$( cd "$p" && bash "$LOOP_ENGINE/evidence-check.sh" openspec/changes/demo --root . --table table.md 2>&1 ); code=$?
  assert_eq 1 "$code" "a citation older than the commit that touched its path is refused: $out"
  assert_contains "$out" "ok   C5 file:line: 1 resolved and in range" "the line number still resolves, which is why C5 cannot see it"
  assert_contains "$out" "FAIL C7 src/module/Foo.kt:2" "the refusal names the citation"
  assert_contains "$out" "$(git -C "$p" log -1 --format=%h -- src/module/Foo.kt)" "and the commit that followed it"
}
