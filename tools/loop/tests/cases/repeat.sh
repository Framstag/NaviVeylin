#!/usr/bin/env bash
# The cases of group `repeat`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'repeat#aRepeatReadIsNamedNotHandedOverAgain'
  printf '%s\n' 'repeat#aVerificationReadIsBoundedNotHandedOverWhole'
  printf '%s\n' 'repeat#aRepeatReadIsCountedAndTheRefusalArmWithholdsIt'
  printf '%s\n' 'repeat#theRecordedZeroKeepsTheRepeatRuleOff'
  printf '%s\n' 'repeat#aBrokenLedgerLeavesTheResultAsReturned'
  printf '%s\n' 'repeat#aRepeatIsRecordedAsWhatItWithheld'
  printf '%s\n' 'repeat#anItemsLedgerSpansItsChildren'
  printf '%s\n' 'repeat#theHookWritesTheItemsLedger'
  printf '%s\n' 'repeat#aPathUnderTheWorktreeIsOneKeyInTwoSpellings'
  printf '%s\n' 'repeat#aShellRangeReadFeedsTheTally'
  printf '%s\n' 'repeat#aRangedReadOfUndeliveredLinesIsServed'
  printf '%s\n' 'repeat#aThirdSingleCallTurnAddsTheNudge'
}

case_repeat_aRepeatReadIsNamedNotHandedOverAgain() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out size lines
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'x'; printf '\nLAST-LINE\n'; } > "$file"
  size=$(wc -c < "$file" | tr -d ' ')
  out="$d/first.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on a first read: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "a first read is handed over whole"
  out="$d/second.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 5 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on a repeat read: $(head -3 "$out")"
  assert_not_contains "$(cat "$out")" 'FIRST-LINE' "a repeat does not put the text into the context a second time"
  assert_not_contains "$(cat "$out")" 'LAST-LINE' "not even the line an earlier result was trusted for"
  assert_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "it is replaced by one line that says the session has it"
  lines=$(grep -c . "$out")
  [ "$lines" -eq 1 ] || fail "the repeat read carried $lines non-empty lines instead of one: $(cat "$out")"
  assert_contains "$(cat "$out")" "$file" "the line names the path the session holds"
  assert_contains "$(cat "$out")" "$size characters" "and the size the earlier read had"
  assert_contains "$(cat "$out")" 'turn 3' "and the turn the text came in at, not the turn the repeat came in on"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' "and the call that reads a range of it instead"
  return 0
}
case_repeat_aRepeatIsRecordedAsWhatItWithheld() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out size kept lines
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'w'; printf '\nLAST-LINE\n'; } > "$file"
  size=$(wc -c < "$file" | tr -d ' ')
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" --record "$d/trims.log" < "$file" > "$d/first.txt" \
    || fail "the result rule exited non-zero on a first read: $(head -3 "$d/first.txt")"
  [ ! -s "$d/trims.log" ] || fail "a first read is recorded as a repeat: $(cat "$d/trims.log")"
  out="$d/second.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 5 --ledger "$d/ledger.txt" --record "$d/trims.log" < "$file" > "$out" \
    || fail "the result rule exited non-zero on a repeat read: $(head -3 "$out")"
  [ -f "$d/trims.log" ] \
    || fail "the repeat rule records nothing of the repeat it replaced: no record at $d/trims.log"
  lines=$(grep -c '^LOOP-TOOL-RESULT-REPEAT: ' "$d/trims.log" || true)
  [ "$lines" -eq 1 ] || fail "the record holds $lines repeat lines for one repeat: $(cat "$d/trims.log")"
  assert_contains "$(cat "$d/trims.log")" "LOOP-TOOL-RESULT-REPEAT: ctx_read chars=$size kept=" \
    "the repeat is recorded with the size the result had, beside the size the child was handed"
  kept=$(sed -n 's/^LOOP-TOOL-RESULT-REPEAT: ctx_read chars=[0-9][0-9]* kept=\([0-9][0-9]*\)$/\1/p' "$d/trims.log")
  [ -n "$kept" ] || fail "the record's repeat line carries no size for what the child was handed: $(cat "$d/trims.log")"
  [ "$kept" -gt 0 ] && [ "$kept" -lt "$size" ] \
    || fail "the size the child was handed ($kept) is no part of the result ($size), so no volume was withheld"
  assert_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "the text replaced is the one line the child is handed"
  assert_not_contains "$(cat "$d/trims.log")" "$file" \
    "and the record names no path — the notice the child reads is where the path is kept"
  # A read whose content changed is a verification and not a repeat (issue #685), so the repeat line counts no withheld
  # volume for it: what that read withholds, when it is over `VERIFICATION_READ_BOUND`, is its own cut (issue #886).
  # This file fits the bound, so the read is whole and the record stays empty either way.
  printf 'EDITED-LINE\n' >> "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 6 --ledger "$d/ledger.txt" --record "$d/edits.log" < "$file" > "$d/edited.txt" \
    || fail "the result rule exited non-zero on the read after an edit: $(head -3 "$d/edited.txt")"
  [ ! -s "$d/edits.log" ] || fail "a read after the session edited the path is recorded as withheld: $(cat "$d/edits.log")"
  return 0
}
case_repeat_anItemsLedgerSpansItsChildren() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file ledger
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what an item has read: tools/pi-trim-result.mjs is not in the tree (issue #858)"
  d=$(scratch)
  ledger="$d/tool-result-ledger.tsv"
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  # The worker's read. The ledger the environment names does not exist yet, so this is the item's first read.
  LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-prompt' \
    node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
      --path "$file" --turn 3 < "$file" > "$d/worker.txt" \
    || fail "the result rule exited non-zero on the item's first read: $(head -3 "$d/worker.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/worker.txt")" "an item's first read is handed over whole"
  # The gate child: another process, its own turn numbers, the same item.
  LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-gate-prompt' \
    node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
      --path "$file" --turn 1 < "$file" > "$d/gate.txt" \
    || fail "the result rule exited non-zero on the item's second child: $(head -3 "$d/gate.txt")"
  assert_not_contains "$(cat "$d/gate.txt")" 'FIRST-LINE' \
    "the item's second child is handed the line, not text its worker already paid for"
  assert_contains "$(cat "$d/gate.txt")" 'LOOP-ALREADY-READ' "and that line says the item already has the path"
  assert_contains "$(cat "$d/gate.txt")" 'worker-prompt' \
    "naming the session that read it, not the one reading it now"
  assert_contains "$(cat "$d/gate.txt")" 'turn 3' "and the turn that session read it at"
  [ -s "$ledger" ] || fail "the ledger the environment named was not written: $ledger holds nothing"
  # A path the worker edited no longer holds the sha the ledger recorded, so the read is a verification: the file's
  # head, and whole here only because this file fits `VERIFICATION_READ_BOUND` (issue #886).
  printf 'EDITED-LINE\n' >> "$file"
  LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-gate-prompt' \
    node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
      --path "$file" --turn 2 < "$file" > "$d/edited.txt" \
    || fail "the result rule exited non-zero on the read after an edit: $(head -3 "$d/edited.txt")"
  assert_contains "$(cat "$d/edited.txt")" 'EDITED-LINE' \
    "a path whose content changed comes back as it stands, whoever read it last"
  assert_not_contains "$(cat "$d/edited.txt")" 'LOOP-ALREADY-READ' \
    "and nothing says the item holds what it no longer does"
  return 0
}
case_repeat_theHookWritesTheItemsLedger() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file ledger harness
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what an item has read: tools/pi-trim-result.mjs is not in the tree (issue #858)"
  d=$(scratch)
  ledger="$d/tool-result-ledger.tsv"
  file="$d/section.md"
  harness="$d/hook.mjs"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  # The extension, driven the way a child drives it: one read, one hook, one ledger.
  {
    printf '%s\n' 'import { readFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const text = readFileSync(file, "utf8");'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' 'const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text }] });'
    printf '%s\n' 'const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' 'process.stdout.write(blocks.map((b) => b.text).join(""));'
  } > "$harness"
  # The worker: the item's first read of that path — handed over whole, and written into the item's ledger.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-prompt' \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" > "$d/worker.txt" \
    || fail "the extension exited non-zero on the item's first read: $(head -3 "$d/worker.txt")"
  assert_contains "$(cat "$d/worker.txt")" 'FIRST-LINE' "the item's first read is handed over whole"
  [ -s "$ledger" ] || fail "the hook wrote no ledger of what the item read: $ledger holds nothing"
  assert_contains "$(cat "$ledger")" 'worker-prompt' "the ledger names the session that read the path"
  # The gate child: another process, the same item, and the read its worker already paid for.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_LEDGER="$ledger" LOOP_CHILD_SESSION='worker-gate-prompt' \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" > "$d/gate.txt" \
    || fail "the extension exited non-zero on the item's second child: $(head -3 "$d/gate.txt")"
  assert_not_contains "$(cat "$d/gate.txt")" 'FIRST-LINE' \
    "the item's second child is handed the line, not text its worker already paid for"
  assert_contains "$(cat "$d/gate.txt")" 'LOOP-ALREADY-READ' "and that line says the item already has the path"
  assert_contains "$(cat "$d/gate.txt")" 'worker-prompt' "naming the session that read it, not the one reading it now"
  return 0
}
case_repeat_aVerificationReadIsBoundedNotHandedOverWhole() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out size kept
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #886)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 6000 /dev/zero | tr '\0' 'y'; printf '\nLAST-LINE\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" < "$file" > "$d/first.txt" \
    || fail "the result rule exited non-zero on the first read: $(head -3 "$d/first.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/first.txt")" "the item's first read is handed over whole"
  # the session's own edit of the path it has already read
  printf 'EDITED-LINE\n' >> "$file"
  size=$(wc -c < "$file" | tr -d ' ')
  out="$d/after-edit.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 4 --ledger "$d/ledger.txt" --record "$d/repeats.log" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the read after an edit: $(head -3 "$out")"
  assert_not_contains "$(cat "$out")" 'LAST-LINE' "the read after the edit is not the whole file again"
  assert_contains "$(cat "$out")" 'FIRST-LINE' "it is the file's head, the part a verification reads"
  assert_contains "$(cat "$out")" 'LOOP-REPEAT-EDIT' "and one line says the path changed since it was read"
  assert_contains "$(cat "$out")" "$file" "naming the path the item holds"
  assert_contains "$(cat "$out")" 'turn 3' "and the turn that read came in at"
  assert_contains "$(cat "$out")" "first 2000 of $size characters" \
    "and the bound it was held to beside the size the file now has"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' "and the call that reads the rest"
  kept=$(wc -c < "$out" | tr -d ' ')
  [ "$kept" -lt "$size" ] || fail "the read after the edit carried $kept of the file's $size characters"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT: ctx_read chars=' "$d/repeats.log" 2>/dev/null || true)" \
    "and the volume it withheld is the record line beside the child's stream"
  assert_not_contains "$(cat "$d/repeats.log")" "$file" \
    "which names no path — the notice the child reads is where the path is kept"
  # …and the bounded read becomes what the next repeat is measured against, its own size and turn.
  out="$d/after-edit-repeat.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 6 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the repeat of the edited text: $(head -3 "$out")"
  assert_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "the unchanged read after it is a repeat again"
  assert_contains "$(cat "$out")" "$size characters" "measured against the content the edit left"
  assert_contains "$(cat "$out")" 'turn 4' "at the turn that content came in"
  # …and the class the bound exempts stays whole: a suite XML is read whole for the `timestamp` order a red run is
  # attributed in (`guidelines/BuildEvidence.md` §4d), and a verification read of one is no exception.
  file="$d/gate.xml"
  { printf '<testsuite name="x">\n'; head -c 6000 /dev/zero | tr '\0' 'q'; printf '\n</testsuite>\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/xml-ledger.txt" < "$file" > "$d/xml-first.txt" \
    || fail "the result rule exited non-zero on the first read of gate evidence: $(head -3 "$d/xml-first.txt")"
  printf 'EDITED-LINE\n' >> "$file"
  out="$d/xml-after-edit.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 4 --ledger "$d/xml-ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the read of gate evidence after an edit: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "gate evidence is handed over whole after an edit too"
  # …and a text that fits the bound is handed over whole, which is the shape most verification reads have: the archive's
  # median result is 825 characters, so this change costs nothing on the reads it does not need to bound.
  file="$d/small.md"
  { printf 'SMALL-FIRST\n'; head -c 600 /dev/zero | tr '\0' 'w'; printf '\nSMALL-LAST\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/small-ledger.txt" < "$file" > "$d/small-first.txt" \
    || fail "the result rule exited non-zero on the first read of a small file: $(head -3 "$d/small-first.txt")"
  printf 'EDITED-LINE\n' >> "$file"
  out="$d/small-after-edit.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 4 --ledger "$d/small-ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero on the read of a small file after an edit: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "a text that fits the bound is handed over whole"
  return 0
}
case_repeat_aRepeatReadIsCountedAndTheRefusalArmWithholdsIt() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file harness out record held size sha
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing counts a second read: tools/pi-trim-result.mjs is not in the tree (issue #925)"
  d=$(scratch)
  harness="$d/hook.mjs"
  # The extension driven the way one child drives it: two reads of one path, one process, and the child's own tally. The
  # edit between them is what makes the second read a read the #685 rule hands over as well — this case is about the
  # count, not about the content, and the `refuse` arm answers the read before that rule asks.
  {
    printf '%s\n' 'import { appendFileSync, readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, first, second] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'async function read() {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const text = readFileSync(file, "utf8");'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(first, await read());'
    printf '%s\n' 'appendFileSync(file, "EDITED-LINE\\n");'
    printf '%s\n' 'writeFileSync(second, await read());'
  } > "$harness"
  # The recorded arm: `measure` counts the read and serves it, so the rule cannot break a child that the default runs.
  # Each arm reads its own file: a case that let one arm's edit stand would measure the second arm against four lines.
  file="$d/measure.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  record="$d/measure.log"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=measure LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first.txt" "$d/second.txt" \
    || fail "the extension exited non-zero under the measure arm: $(head -3 "$d/second.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/second.txt")" "under measure a second read is handed over whole"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ' "$record" 2>/dev/null || true)" \
    "and it is counted — the first read is no repeat and the second one is"
  assert_contains "$(cat "$record")" 'arm=measure' "the record says which arm answered the read"
  assert_contains "$(cat "$record")" 'turn=2' "and the turn it came in at, not the turn the earlier text did"
  # …and the value the record does not declare is `measure` too, never the arm that withholds.
  file="$d/word.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ='refused?' LOOP_TOOL_RESULT_TRIM_RECORD="$d/word.log" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first-word.txt" "$d/second-word.txt" \
    || fail "the extension exited non-zero on a value it does not declare: $(head -3 "$d/second-word.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/second-word.txt")" \
    "a word the rule does not declare serves the read: the arm that cannot break a child is the fallback"
  # The `refuse` arm answers the read with the earlier result's line range and a refusal line, and no text travels twice.
  file="$d/refuse.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  record="$d/refuse.log"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first-refused.txt" "$d/second-refused.txt" \
    || fail "the extension exited non-zero under the refuse arm: $(head -3 "$d/second-refused.txt")"
  out=$(cat "$d/second-refused.txt")
  assert_not_contains "$out" 'MIDDLE-LINE' "under refuse the text is not sent to the child a second time"
  assert_not_contains "$out" 'EDITED-LINE' "not even the edit the child itself made"
  assert_contains "$out" '[LOOP-REPEAT-READ' "it is answered with a refusal line"
  assert_contains "$out" 'lines:1-3' "naming the earlier result's line range, the range it can ask for"
  assert_contains "$out" "$file" "and the path the child holds"
  size=$(wc -c < "$d/first-refused.txt" | tr -d ' ')
  assert_contains "$out" "$size characters" "and the size the earlier result had"
  assert_contains "$out" 'turn 1' "at the turn that result came in"
  [ "$(grep -c . "$d/second-refused.txt")" -eq 1 ] \
    || fail "the refused read carried more than its one line: $out"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ' "$record" 2>/dev/null || true)" \
    "a refused read is counted as well as a served one"
  assert_contains "$(cat "$record")" 'arm=refuse' "and its line names the arm that withheld it"
  # …and the read a child was never handed is served: the item's ledger already held that path, so this child's first read
  # was replaced by the item's notice, and a refusal here would name lines the child does not hold.
  held="$d/held.md"
  printf 'HELD-FIRST\nHELD-MIDDLE\nHELD-LAST\n' > "$held"
  sha=$(sha256sum < "$held" | cut -c1-32)
  printf '%s\t%s\t%s\t%s\t%s\n' "$sha" 1 "$(wc -c < "$held" | tr -d ' ')" worker-prompt "$held" > "$d/item-ledger.tsv"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_LEDGER="$d/item-ledger.tsv" \
    node "$harness" "$held" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/first-held.txt" "$d/second-held.txt" \
    || fail "the extension exited non-zero on a path the item held: $(head -3 "$d/second-held.txt")"
  assert_contains "$(cat "$d/first-held.txt")" 'LOOP-ALREADY-READ' \
    "the item's ledger withholds the child's first read of a path it already holds"
  out=$(cat "$d/second-held.txt")
  assert_not_contains "$out" '[LOOP-REPEAT-READ' \
    "so the read that follows is served: a refusal would name lines this child was never handed"
  assert_contains "$out" 'EDITED-LINE' "it is handed the file as it stands, edit and all"
  return 0
}
case_repeat_theRecordedZeroKeepsTheRepeatRuleOff() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 0 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger.txt" < "$file" > "$d/first.txt" \
    || fail "the result rule exited non-zero with no bound: $(head -3 "$d/first.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/first.txt")" "with no bound the first read is handed over whole"
  out="$d/second.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 0 --tool ctx_read \
    --path "$file" --turn 5 --ledger "$d/ledger.txt" < "$file" > "$out" \
    || fail "the result rule exited non-zero with no bound on a repeat: $(head -3 "$out")"
  assert_eq "$(cat "$file")" "$(cat "$out")" "and so is the repeat: no bound is no repeat rule"
  assert_not_contains "$(cat "$out")" 'LOOP-ALREADY-READ' "and nothing says the session has it"
  [ ! -s "$d/ledger.txt" ] || fail "a bound of 0 still keeps a ledger: $(cat "$d/ledger.txt")"
  return 0
}
case_repeat_aBrokenLedgerLeavesTheResultAsReturned() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out status
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #685)"
  d=$(scratch)
  file="$d/section.md"
  { printf 'FIRST-LINE\n'; head -c 600 /dev/zero | tr '\0' 'w'; printf '\nLAST-LINE\n'; } > "$file"
  mkdir -p "$d/ledger-dir"
  out="$d/broken.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --path "$file" --turn 3 --ledger "$d/ledger-dir" < "$file" > "$out"
  status=$?
  assert_eq "0" "$status" "a ledger the process cannot read or write does not fail the read"
  assert_eq "$(cat "$file")" "$(cat "$out")" "and the result is exactly what the tool returned"
  return 0
}
case_repeat_aPathUnderTheWorktreeIsOneKeyInTwoSpellings() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d wt file out1 out2 harness record
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing keys a read: tools/pi-trim-result.mjs is not in the tree (issue #1009)"
  d=$(scratch)
  wt="$d/worktree/loop"
  mkdir -p "$wt/app"
  file="$wt/app/notes.md"
  printf 'FIRST-LINE\nSECOND-LINE\nLAST-LINE\n' > "$file"
  harness="$d/hook.mjs"
  # One child, two reads of one file: the absolute path under the worktree first, then the path the child's own working
  # directory gives it. The text is the same file every time — what differs is only what the tool call was handed.
  {
    printf '%s\n' 'import { readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, first, second, absolute, relative] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'async function read(spelling) {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const text = readFileSync(file, "utf8");'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: spelling }, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(first, await read(absolute));'
    printf '%s\n' 'writeFileSync(second, await read(relative));'
  } > "$harness"
  out1="$d/first.txt"
  out2="$d/second.txt"
  record="$d/record.log"
  LOOP_WORKTREE="$wt" LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_MAX_CHARS=8000 \
    LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$out1" "$out2" "$file" app/notes.md \
    || fail "the extension exited non-zero on two spellings of one path: $(head -3 "$out2")"
  assert_eq "$(cat "$file")" "$(cat "$out1")" "the read of the absolute path is handed over whole — it is the first"
  # The second read is the repeat the first made, so the arm answers it with the range the child holds — named by the key,
  # not by the spelling that came in, so the child is never sent to read a path its working directory cannot reach.
  assert_contains "$(cat "$out2")" '[LOOP-REPEAT-READ: app/notes.md ' \
    "the read of the relative path is answered as the repeat of the same file"
  assert_contains "$(cat "$out2")" 'as lines:1-3' "and it names the range the earlier read holds"
  assert_contains "$(cat "$out2")" 'at turn 1' "and the turn that read came in at, not this one"
  assert_not_contains "$(cat "$out2")" 'SECOND-LINE' "while the text itself is not sent again"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=2 arm=refuse$' "$record" 2>/dev/null || true)" \
    "and one record line counts the second read, so the figure and the refusal cannot disagree"
  return 0
}
case_repeat_aShellRangeReadFeedsTheTally() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out1 out2 harness record
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing keys a shell read: tools/pi-trim-result.mjs is not in the tree (issue #1009)"
  d=$(scratch)
  file="$d/section.md"
  printf 'FIRST-LINE\nSECOND-LINE\nLAST-LINE\n' > "$file"
  harness="$d/hook.mjs"
  # A shell range read of the first two lines, then the whole file through a read tool in the next turn. The range text is
  # what the shell returned; the second block's text is the file as it stands, which is what that call is handed.
  {
    printf '%s\n' 'import { readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, first, second] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const text = (out, fallback) => {'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text: fallback }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '};'
    printf '%s\n' 'const range = "FIRST-LINE\nSECOND-LINE\n";'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' "const shell = await handlers.get(\"tool_result\")({ toolName: \"ctx_shell\", input: { command: \`sed -n '1,2p' \${file}\` }, content: [{ type: \"text\", text: range }] });"
    printf '%s\n' 'writeFileSync(first, text(shell, range));'
    printf '%s\n' 'const whole = readFileSync(file, "utf8");'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' 'const read = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text: whole }] });'
    printf '%s\n' 'writeFileSync(second, text(read, whole));'
  } > "$harness"
  out1="$d/range.txt"
  out2="$d/whole.txt"
  record="$d/record.log"
  LOOP_REPEAT_READ=measure LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$out1" "$out2" \
    || fail "the extension exited non-zero on a range read: $(head -3 "$out2")"
  assert_eq "$(printf 'FIRST-LINE\nSECOND-LINE')" "$(cat "$out1")" "the shell range read is handed over as the shell returned it"
  assert_eq "$(cat "$file")" "$(cat "$out2")" "and the whole read that follows is served, because the tally holds it now"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=2 arm=measure$' "$record" 2>/dev/null || true)" \
    "the read after the range read is counted as the second read of that path"
  # …and under the arm that withholds, nothing is withheld: a child that held two lines of a file is entitled to the file,
  # so the refusal never fires on a path whose own read was a range.
  file="$d/refused.md"
  printf 'FIRST-LINE\nSECOND-LINE\nLAST-LINE\n' > "$file"
  LOOP_REPEAT_READ=refuse LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_TRIM_RECORD="$d/refuse.log" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/range2.txt" "$d/whole2.txt" \
    || fail "the extension exited non-zero under the refusal arm: $(head -3 "$d/whole2.txt")"
  assert_eq "$(cat "$file")" "$(cat "$d/whole2.txt")" "under refuse the whole read is still served, because the range read was no whole read"
  assert_not_contains "$(cat "$d/whole2.txt")" 'LOOP-REPEAT-READ' "and no range is named at a child that never held one"
  assert_eq "1" "$(grep -c '^LOOP-TOOL-RESULT-REPEAT-READ: ctx_read turn=2 arm=refuse$' "$d/refuse.log" 2>/dev/null || true)" \
    "while the second read is counted under that arm too"
  # The range read is the child's, not the item's: the tally of what the item holds is keyed by the whole text a read tool
  # returned, and a range of a file is not that text, so nothing is written beside the item's stream for it.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_LEDGER="$d/ledger.tsv" \
    LOOP_TOOL_RESULT_TRIM_RECORD="$d/ledger-record.log" \
    node "$harness" "$d/section.md" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d/range3.txt" "$d/whole3.txt" \
    || fail "the extension exited non-zero with an item ledger named: $(head -3 "$d/whole3.txt")"
  assert_not_contains "$(cat "$d/ledger.tsv" 2>/dev/null || true)" "$d/section.md" \
    "a shell range read writes no line to the item's ledger — the item does not hold that text"
  return 0
}
case_repeat_aRangedReadOfUndeliveredLinesIsServed() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d file out1 out2 out3 out4 harness record size raw
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing knows what a session already read: tools/pi-trim-result.mjs is not in the tree (issue #1478)"
  d=$(scratch)
  file="$d/section.md"
  {
    printf 'LINE01-abcdefgh\n'
    printf 'LINE02-abcdefgh\n'
    printf 'LINE03-abcdefgh\n'
    printf 'LINE04-abcdefgh\n'
    printf 'LINE05-abcdefgh\n'
    printf 'LINE06-abcdefgh\n'
    printf 'LINE07-abcdefgh\n'
    printf 'LINE08-abcdefgh\n'
    printf 'LINE09-abcdefgh\n'
    printf 'LINE10-abcdefgh\n'
    printf 'LINE11-abcdefgh\n'
    printf 'LINE12-abcdefgh\n'
  } > "$file"
  harness="$d/hook.mjs"
  # One child, the reads of the issue: a whole read the bound cuts at line 6, the same whole read again, then a ranged
  # read of lines 7-12 the child was never handed, then a whole read again.
  {
    printf '%s\n' 'import { readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension, out1, out2, out3, out4] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const raw = readFileSync(file, "utf8");'
    printf '%s\n' 'const range = raw.split("\n").slice(6, 12).join("\n") + "\n";'
    printf '%s\n' 'async function read(input, text) {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(out1, await read({ path: file }, raw));'
    printf '%s\n' 'writeFileSync(out2, await read({ path: file }, raw));'
    printf '%s\n' 'writeFileSync(out3, await read({ path: file, mode: "lines:7-12" }, range));'
    printf '%s\n' 'writeFileSync(out4, await read({ path: file }, raw));'
  } > "$harness"
  out1="$d/first.txt"; out2="$d/second.txt"; out3="$d/ranged.txt"; out4="$d/fourth.txt"
  record="$d/record.log"
  LOOP_REPEAT_READ=refuse LOOP_REPEAT_READ_REFUSALS=0 LOOP_TOOL_RESULT_MAX_CHARS=96 \
    LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$out1" "$out2" "$out3" "$out4" \
    || fail "the extension exited non-zero on the ranged read: $(head -3 "$out3")"
  size=$(wc -m < "$out1" | tr -d ' ')
  raw=$(wc -c < "$file" | tr -d ' ')
  assert_contains "$(cat "$out1")" 'LINE06-abcdefgh' "the bound keeps the first six lines of the whole read"
  assert_contains "$(cat "$out3")" 'LINE07-abcdefgh' \
    "a ranged read of lines the child was never handed is served"
  assert_contains "$(cat "$out3")" 'LINE12-abcdefgh' "to the last line the range names"
  assert_not_contains "$(cat "$out3")" 'LOOP-REPEAT-READ' \
    "and is not answered with the refusal the delivered range earned"
  assert_contains "$(cat "$out2")" '[LOOP-REPEAT-READ' "a whole read of a held path is still refused"
  assert_not_contains "$(cat "$out2")" 'LINE01' "with none of the text"
  assert_contains "$(cat "$out2")" 'as lines:1-6' \
    "naming the delivered range and not the raw line count of the file"
  assert_not_contains "$(cat "$out2")" 'lines:1-12' "which is the raw file's, not the range the child holds"
  assert_contains "$(cat "$out2")" "$size characters" "and the delivered size, not the whole file's"
  assert_not_contains "$(cat "$out2")" "$raw characters" "which is the size the child was never handed"
  assert_contains "$(cat "$out2")" 'ctx_read mode="lines:1-6"' \
    "and pointing at the range the child can actually read"
  assert_contains "$(cat "$out4")" '[LOOP-REPEAT-READ' \
    "a whole read after the served range is still refused, because the path is held"
  return 0
}
case_repeat_aThirdSingleCallTurnAddsTheNudge() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d ext harness record out three doubled broken off
  ext="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$ext" ] \
    || fail "nothing nudges a chain of single-call turns: tools/pi-trim-result.mjs is not in the tree (issue #1477)"
  d=$(scratch)
  record="$d/nudges.log"
  harness="$d/nudge.mjs"
  # The extension driven the way a child's next request is built: the context hook is handed a copy of the session's
  # messages — one transcript of three assistant turns whose calls each carried one tool call, one of three turns whose
  # calls each carried two, and one whose single-call chain a two-call turn breaks. The first is asked twice, so two
  # firings must leave two record lines.
  {
    printf '%s\n' 'import { existsSync, readFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , extension, record] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const turn = (calls) => ({ role: "assistant", content: [{ type: "text", text: "turn" }, ...Array.from({ length: calls }, (_, i) => ({ type: "toolCall", id: "c" + i, name: "ctx_read", arguments: {} }))] });'
    printf '%s\n' 'const transcript = (calls) => [{ role: "user", content: [{ type: "text", text: "work" }] }, ...calls.map((n, i) => [turn(n), { role: "toolResult", toolCallId: "c0", toolName: "ctx_read", content: [{ type: "text", text: "result" }] }]).flat()];'
    printf '%s\n' 'const line = (m) => (m && m.content && m.content[0] && m.content[0].text) || "";'
    printf '%s\n' 'const ask = async (messages) => {'
    printf '%s\n' '  const before = JSON.stringify(messages);'
    printf '%s\n' '  const answer = await handlers.get("context")({ messages });'
    printf '%s\n' '  return { out: answer && answer.messages ? answer.messages : messages, length: (answer && answer.messages ? answer.messages.length : messages.length) - messages.length, kept: JSON.stringify(messages) === before };'
    printf '%s\n' '};'
    printf '%s\n' 'const three = transcript([1, 1, 1]);'
    printf '%s\n' 'const first = await ask(three);'
    printf '%s\n' 'const second = await ask(three);'
    printf '%s\n' 'const doubled = await ask(transcript([2, 2, 2]));'
    printf '%s\n' 'const broken = await ask(transcript([1, 2, 1, 1]));'
    printf '%s\n' 'process.stdout.write(`THREE: ${first.out.map(line).join("\\n")}\n`);'
    printf '%s\n' 'process.stdout.write(`LENGTH: ${first.length}\n`);'
    printf '%s\n' 'process.stdout.write(`TRANSCRIPT: ${first.kept && second.kept ? "kept" : "changed"}\n`);'
    printf '%s\n' 'process.stdout.write(`DOUBLED: ${doubled.out.map(line).join("\\n")}\n`);'
    printf '%s\n' 'process.stdout.write(`BROKEN: ${broken.out.map(line).join("\\n")}\n`);'
    printf '%s\n' 'const text = existsSync(record) ? readFileSync(record, "utf8") : "";'
    printf '%s\n' 'process.stdout.write(`RECORD: ${text}\n`);'
  } > "$harness"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_BATCH_NUDGE_TURNS=3 LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$ext" "$record" > "$d/out.txt" 2>&1 \
    || fail "the extension exited non-zero on the batch nudge: $(head -3 "$d/out.txt")"
  three=$(grep -m1 '^THREE:' "$d/out.txt" || true)
  assert_contains "$three" '[LOOP-BATCH-NUDGE: 3 single-call turns — batch independent reads/greps/sed into one turn]' \
    "three consecutive single-call turns append the batch nudge line to the request"
  assert_eq "1" "$(sed -n 's/^LENGTH: //p' "$d/out.txt" | head -1)" \
    "the nudge is one line appended to the request"
  assert_contains "$(cat "$d/out.txt")" 'TRANSCRIPT: kept' \
    "the session's own messages keep no nudge, so the transcript is changed only in the request"
  doubled=$(grep -m1 '^DOUBLED:' "$d/out.txt" || true)
  assert_not_contains "$doubled" 'LOOP-BATCH-NUDGE' \
    "three turns that each carry two calls carry no nudge"
  broken=$(grep -m1 '^BROKEN:' "$d/out.txt" || true)
  assert_not_contains "$broken" 'LOOP-BATCH-NUDGE' \
    "a two-call turn breaks the chain, so the two single-call turns after it carry no nudge"
  assert_eq "2" "$(grep -c '^LOOP-BATCH-NUDGE: 3 single-call turns$' "$record" 2>/dev/null || true)" \
    "each firing appends one record line, so two requests are counted as two"
  # `0` is the arm that leaves every request exactly as the session holds it: a project that records no nudge is not a
  # child told to batch turns it did not make.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_BATCH_NUDGE_TURNS=0 LOOP_TOOL_RESULT_TRIM_RECORD="$d/off.log" \
    node "$harness" "$ext" "$d/off.log" > "$d/off.txt" 2>&1 \
    || fail "the extension exited non-zero with the nudge rule off: $(head -3 "$d/off.txt")"
  off=$(grep -m1 '^THREE:' "$d/off.txt" || true)
  assert_not_contains "$off" 'LOOP-BATCH-NUDGE' "with the key 0 every request stands as the session holds it"
  assert_eq "0" "$(cat "$d/off.log" 2>/dev/null | grep -c '^LOOP-BATCH-NUDGE: ' || true)" \
    "and a request with no nudge appends no record line"
  return 0
}
