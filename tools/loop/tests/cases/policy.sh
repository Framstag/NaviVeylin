#!/usr/bin/env bash
# The cases of group `policy`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'policy#aShellTreeSearchIsRefusedAndARecipeIsNot'
  printf '%s\n' 'policy#aRangeReadOfATrackedFileIsRefusedAndALogIsNot'
  printf '%s\n' 'policy#aTailRangeReadOfATrackedFileIsRefusedAndALogTailIsNot'
}

case_policy_aShellTreeSearchIsRefusedAndARecipeIsNot() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/look.sh tools/pi-shell-refusal.mjs
  local rule d probe answer status
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] \
    || fail "nothing refuses a shell tree search: tools/pi-shell-refusal.mjs is not in the tree (issue #687)"
  d=$(scratch)
  local cmd out instead
  # Each line is the call and the tool that answers it, because the refusal's whole value is that it names one: a block
  # that says only "no" costs the turn it was meant to save. `cat`/`head` answer with `ctx_read`, `ls` with `ctx_ls`,
  # and a pattern with `look.sh`.
  while IFS='|' read -r cmd instead; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "3" "$status" "a shell tree search is refused (exit $status): $cmd -- $out"
    assert_contains "$out" "REFUSED" "and the refusal is what it prints: $cmd -- $out"
    assert_contains "$out" "$instead" "and it names the call that answers the question instead: $cmd -- $out"
  done <<'SEARCHES'
grep -rn "14\.0" app/src/test|look.sh
grep -n foo tools/loop/tests/loop-cases.sh|look.sh
cat guidelines/Build.md|ctx_read
head -n 20 AGENTS.md|ctx_read
ls openspec/changes/archive|ctx_ls
find . -name '*.kt'|look.sh
wc -l app/build.gradle.kts|look.sh
awk '/x/' tools/look.sh|look.sh
grep -rn TODO|look.sh
SEARCHES

  # …and the recipes that are not a tree search, which a policy that read its verbs alone would have deleted: the
  # gate's own command, a device log filtered by a pipe, a range read of a known log, and a report read by pattern.
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "0" "$status" "a call that reads a known file or a stream is left alone (exit $status): $cmd -- $out"
    assert_contains "$out" "ALLOWED" "and it is handed to the child unchanged: $cmd -- $out"
  done <<'RECIPES'
./gradlew test -PforceTests -PjvmTestsOnly --no-build-cache
bash tools/loop/tests/loop-selftest.sh --files tools/look.sh
adb -s emulator-5554 logcat -d | grep -E 'Diag/(HOST|SESSION)'
sed -n '1,180p' ki_processing_failures.log
tail -n 200 app/build/reports/x.log
grep -E 'BUILD SUCCESSFUL|BUILD FAILED' /tmp/build-app.log | head
grep -o 'tests="[0-9]*"' core/build/reports/kover/reportDebug.xml | tail -1
echo "$L" | grep -c 'lock OK'
jq -r '.[].number' /tmp/tracker.json | sort | uniq -d
RECIPES

  # The extension itself: the file is a hook, not a flag the agent happens to accept, and the hook blocks the call with
  # a reason rather than failing it. Driven through the factory the agent calls, with a stand-in for its API, so the
  # assertion is on the policy and not on a model, a token or an agent.
  probe="$d/probe.mjs"
  cat > "$probe" <<'PROBE'
import { pathToFileURL } from "node:url";
const mod = await import(pathToFileURL(process.env.RULE).href);
const handlers = {};
mod.default({ on: (name, fn) => { handlers[name] = fn; } });
const call = (toolName, input) => handlers.tool_call({ toolName, input });
const blocked = await call("ctx_shell", { command: "grep -rn foo app/src" });
const allowed = await call("ctx_shell", { command: "./gradlew :app:assembleDebug" });
const other = await call("ctx_read", { path: "app/src/x.kt" });
const empty = await call("ctx_shell", {});
console.log(JSON.stringify({
  hook: typeof handlers.tool_call,
  block: !!blocked && blocked.block === true,
  reason: (blocked && blocked.reason) || "",
  allowed: allowed === undefined,
  other: other === undefined,
  empty: empty === undefined,
}));
PROBE
  answer=$(RULE="$rule" node "$probe" 2>&1) || fail "the policy's factory could not be driven: $answer"
  assert_contains "$answer" '"hook":"function"' "the extension registers the tool_call hook: $answer"
  assert_contains "$answer" '"block":true' "and a shell grep over the tree is blocked: $answer"
  assert_contains "$answer" '"allowed":true' "while ./gradlew is handed to the child: $answer"
  assert_contains "$answer" '"other":true' "a tool that is not a shell is not the policy's business: $answer"
  assert_contains "$answer" '"empty":true' "and a shell call with no command is not a failure: $answer"
  return 0
}
case_policy_aRangeReadOfATrackedFileIsRefusedAndALogIsNot() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/loop/tests/loop-mutations.sh tools/pi-shell-refusal.mjs tools/look.sh
  local rule out status
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] || fail "nothing refuses a range read of the tree: tools/pi-shell-refusal.mjs is not in the tree (issue #1006)"
  out=$(node "$rule" --command "sed -n '100,130p' guidelines/Build.md" 2>&1); status=$?
  assert_eq "3" "$status" "a range read of a tracked file is refused (exit $status): $out"
  assert_contains "$out" "REFUSED" "and the refusal is what it prints: $out"
  assert_contains "$out" '`ctx_read path=<path> offset=<N> limit=<M>`' "and it names the call that reads the range instead: $out"
  assert_contains "$out" "2 000 lines" "and does not pretend that call has no bound: $out"

  # `sed -i` writes a file and `sed -e`/`sed` filter a stream; a quiet `sed` whose script is a substitution prints no
  # range either, so none of them reads a range of the tree, and a `sed` that names no path reads the pipe it stands in.
  # The log the gate reads back is `ki_processing_failures.log` at the root — untracked, machine-local, under no generated
  # segment — and `/tmp/build-app.log` is the one outside the tree; neither is a file of the tree, so neither is refused.
  # The item directory is the loop's own artefact — a relative token inside one names no file of the tree either.
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "0" "$status" "a range read that names no file of the tree is left alone (exit $status): $cmd -- $out"
    assert_contains "$out" "ALLOWED" "and it is handed to the child unchanged: $cmd -- $out"
  done <<'RANGES'
sed -n '1,180p' ki_processing_failures.log
sed -n '100,130p' /tmp/build-app.log
sed -n '100,230p' .pi/issue-loop/items/1006/worker-prompt.md
adb logcat -d | sed -n '1,20p'
sed -n '1,20p'
sed -i 's/foo/bar/' guidelines/Build.md
sed -e 's/foo/bar/' guidelines/Build.md
sed 's/foo/bar/' tools/look.sh
sed -n 's/foo/bar/p' tools/look.sh
RANGES

  out=$(node "$rule" --cwd ".pi/issue-loop/items/1006" --command "sed -n '100,130p' gate.log" 2>&1); status=$?
  assert_eq "0" "$status" "a child standing in its item directory reads its own log by range (exit $status): $out"
  assert_contains "$out" "ALLOWED" "and the item artefact is not the tree: $out"
  return 0
}
case_policy_aTailRangeReadOfATrackedFileIsRefusedAndALogTailIsNot() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-shell-refusal.mjs
  local rule out status
  rule="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$rule" ] || fail "nothing refuses a range read of the tree: tools/pi-shell-refusal.mjs is not in the tree (issue #1083)"
  out=$(node "$rule" --command "tail -n +688 guidelines/Build.md" 2>&1); status=$?
  assert_eq "3" "$status" "a range `tail` of a tracked file is refused (exit $status): $out"
  assert_contains "$out" "REFUSED" "and the refusal is what it prints: $out"
  assert_contains "$out" '`ctx_read path=<path> offset=<N> limit=<M>`' "and it names the call that reads the range instead: $out"
  assert_contains "$out" "2 000 lines" "and does not pretend that call has no bound: $out"
  assert_not_contains "$out" '`tail -n`' "and it no longer offers a shell `tail` as how this tree is read: $out"

  # The count is the count and not a path: the same read spelled with the range flag attached is the same refusal, and
  # a count in front of a tracked file does not excuse the verb. The three are the control that the numeric skip did
  # not weaken the rule it is there to keep precise.
  out=$(node "$rule" --command "tail -688 guidelines/Build.md" 2>&1); status=$?
  assert_eq "3" "$status" "a range `tail` with the flag attached is refused too (exit $status): $out"
  out=$(node "$rule" --command "head -n 20 AGENTS.md" 2>&1); status=$?
  assert_eq "3" "$status" "and a count excuses the same read under no other verb (exit $status): $out"
  out=$(node "$rule" --command "grep 5 /tmp/build-app.log" 2>&1); status=$?
  assert_eq "0" "$status" "a numeric pattern does not swallow the path beside it (exit $status): $out"

  # What the refusal still names as the shell's, one line each. `-n <N>` is the case the old allowance was masking: the
  # number is not an operand, so the file the command names is the only one the rule reads — a build report, the loop's
  # own log at the root, a log outside the tree, an item's own artefact — and a pipe tail reads the command before it.
  while IFS= read -r cmd; do
    [ -n "$cmd" ] || continue
    out=$(node "$rule" --command "$cmd" 2>&1); status=$?
    assert_eq "0" "$status" "a range `tail` that names no file of the tree is left alone (exit $status): $cmd -- $out"
    assert_contains "$out" "ALLOWED" "and it is handed to the child unchanged: $cmd -- $out"
  done <<'TAILS'
tail -n 200 app/build/reports/x.log
tail -n 200 ki_processing_failures.log
tail -n 40 /tmp/build-app.log
tail -n 100 .pi/issue-loop/items/1083/gate.log
adb logcat -d | tail -n 40
TAILS
  return 0
}
