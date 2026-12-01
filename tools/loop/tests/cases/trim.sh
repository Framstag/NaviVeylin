#!/usr/bin/env bash
# The cases of group `trim`, moved out of `tools/loop/tests/loop-cases.sh` by `tools/loop/tests/split-cases.sh` (issue #1131).
# Sourced by `tools/loop/tests/loop-cases.sh` through `LOOP_CASE_FILES`; the bodies below are byte-identical to the text the
# cases file carried, and their dispatch arms stay in `tools/loop/tests/loop-case-index.sh` because an arm names a function that
# still exists.
#
# The declared set of this file alone: the driver reads `loop_shell_cases` immediately after this source
# (issue #1122), so a row here is a row of the suite and never a second declaration of it.
loop_shell_cases() {
  printf '%s\n' 'trim#aResultAboveTheBoundIsTrimmedAndNamed'
  printf '%s\n' 'trim#aResultUnderTheBoundIsHandedOverWhole'
  printf '%s\n' 'trim#aResultBetweenTheNewBoundAndTheOldOneArrivesCut'
  printf '%s\n' 'trim#theTrimIsRecorded'
  printf '%s\n' 'trim#aResultOlderThanTheAgeIsStubbedAndNamed'
}

case_trim_aResultAboveTheBoundIsTrimmedAndNamed() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d big out kept n
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  # 20 005 characters, so the cut is checkable by its prefix and by the tail that must not survive.
  big="$d/big.txt"
  { head -c 20000 /dev/zero | tr '\0' 'a'; printf 'TAIL\n'; } > "$big"
  out="$d/trimmed.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --record "$d/trims.log" < "$big" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  kept=$(head -c 8000 "$big")
  assert_eq "$kept" "$(head -c 8000 "$out")" "the first <bound> characters are handed over unchanged"
  assert_not_contains "$(cat "$out")" "TAIL" "nothing past the bound reaches the child's context"
  assert_contains "$(cat "$out")" "LOOP-TRIMMED" "the trim is named in the result the child reads"
  assert_contains "$(cat "$out")" "20005" "the line names the size the result had"
  assert_contains "$(cat "$out")" "8000" "and the bound it was cut to"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' \
    "and how to read the rest, so a reader can re-read the range the notice names"
  assert_not_contains "$(cat "$out")" 'sed' \
    "and no shell range read beside it: the alternative a child took instead of the tool is what issue #1007 measured"
  n=$(wc -c < "$out")
  [ "$n" -lt 9000 ] || fail "the trimmed result still carries $n characters against a bound of 8000"
  return 0
}
case_trim_aResultUnderTheBoundIsHandedOverWhole() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs tools/loop/loop.conf
  local d small exact out recorded
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  [ "$recorded" -gt 1001 ] \
    || fail "this arm needs a recorded bound above its own 1 001-character fixture and the tree records $recorded"
  small="$d/small.txt"
  { head -c 1000 /dev/zero | tr '\0' 'b'; printf 'END\n'; } > "$small"
  out="$d/handed.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound "$recorded" --tool ctx_read \
    --record "$d/trims.log" < "$small" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  assert_eq "$(cat "$small")" "$(cat "$out")" "a result at or under the bound is handed over unchanged"
  assert_contains "$(cat "$out")" "END" "its last line included"
  assert_not_contains "$(cat "$out")" "LOOP-TRIMMED" "and carries no notice about a bound it stayed under"
  [ ! -s "$d/trims.log" ] \
    || fail "a result under the bound is recorded as trimmed: $(cat "$d/trims.log")"
  # The boundary is the scenario's own word ("at most the recorded bound"), so the exact length is driven too and
  # not only a result comfortably under it: a `<=` that became `<` would cut a result of exactly <bound>
  # characters to an empty prefix and a notice, and the case above would not notice (review of #660, round 1).
  exact="$d/exact.txt"
  head -c "$recorded" /dev/zero | tr '\0' 'c' > "$exact"
  out="$d/exact-out.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound "$recorded" --tool ctx_read \
    --record "$d/exact-trims.log" < "$exact" > "$out" \
    || fail "the bound exited non-zero at the boundary: $(head -3 "$out")"
  assert_eq "$(wc -c < "$exact")" "$(wc -c < "$out")" "a result of exactly the bound is handed over whole"
  assert_not_contains "$(cat "$out")" "LOOP-TRIMMED" "with no notice at the boundary either"
  [ ! -s "$d/exact-trims.log" ] \
    || fail "a result of exactly the bound is recorded as trimmed: $(cat "$d/exact-trims.log")"
  return 0
}
case_trim_aResultBetweenTheNewBoundAndTheOldOneArrivesCut() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs tools/loop/loop.conf
  local d result out recorded kept size
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  [ "$recorded" -gt 0 ] || fail "this case is about a bound and the tree records none"
  result="$d/between.txt"
  { head -c 2000 /dev/zero | tr '\0' 'a'; printf 'CUT-AWAY\n'; head -c 993 /dev/zero | tr '\0' 'b'; } > "$result"
  size=$(wc -c < "$result")
  out="$d/between-out.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound "$recorded" --tool ctx_shell \
    --record "$d/trims.log" < "$result" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  kept=$(head -c "$recorded" "$result")
  assert_eq "$kept" "$(head -c "$recorded" "$out")" "the first <bound> characters are handed over unchanged"
  assert_not_contains "$(cat "$out")" "CUT-AWAY" "nothing past the recorded bound reaches the child's context"
  assert_contains "$(cat "$out")" "LOOP-TRIMMED" "the trim is named in the result the child reads"
  assert_contains "$(cat "$out")" "$size" "the line names the size the result had"
  assert_contains "$(cat "$out")" "$recorded" "and the bound it was cut to"
  assert_contains "$(cat "$out")" 'ctx_read mode="lines:N-M"' \
    "and how to read the rest, so a reader can re-read the range it names"
  assert_not_contains "$(cat "$out")" 'sed' \
    "and no shell range read beside it: the alternative a child took instead of the tool is what issue #1007 measured"
  assert_contains "$(cat "$d/trims.log")" "kept=$recorded" \
    "and the trim is recorded at the bound the result met, not at the one it stayed under"
  return 0
}
case_trim_theTrimIsRecorded() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d big out
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds a tool result: tools/pi-trim-result.mjs is not in the tree (issue #660)"
  d=$(scratch)
  big="$d/big.txt"
  { head -c 20000 /dev/zero | tr '\0' 'a'; printf 'TAIL\n'; } > "$big"
  out="$d/trimmed.txt"
  node "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" --bound 8000 --tool ctx_read \
    --record "$d/trims.log" < "$big" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  assert_eq "LOOP-TOOL-RESULT-TRIM: ctx_read chars=20005 kept=8000" "$(cat "$d/trims.log")" \
    "the trim is recorded once, with the tool, the size it cut and the bound it cut to"
  return 0
}
case_trim_aResultOlderThanTheAgeIsStubbedAndNamed() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs
  local d ext file record harness size aged young off
  ext="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$ext" ] \
    || fail "nothing drops a result by age: tools/pi-trim-result.mjs is not in the tree (issue #1002)"
  d=$(scratch)
  file="$d/section.md"
  record="$d/trims.log"
  { printf 'FIRST-LINE\n'; head -c 400 /dev/zero | tr '\0' 'z'; printf '\nLAST-LINE\n'; } > "$file"
  size=$(wc -c < "$file")
  harness="$d/age.mjs"
  # The extension, driven the way a child drives it: one read at turn 1, then the request at two ages — one turn short of
  # the recorded number and at it. `structuredClone` is the hook's own copy: the array the session holds is not the one
  # the rule is handed, and the case reads that array back to prove the text is still there.
  {
    printf '%s\n' 'import { readFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, extension] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'const turns = Number.parseInt(process.env.LOOP_TOOL_RESULT_AGE_TURNS || "0", 10) || 0;'
    printf '%s\n' 'const text = readFileSync(file, "utf8");'
    printf '%s\n' 'await handlers.get("turn_start")();'
    printf '%s\n' 'const handed = await handlers.get("tool_result")({ toolCallId: "call_1", toolName: "ctx_read", input: { path: file }, content: [{ type: "text", text }] });'
    printf '%s\n' 'const kept = handed && handed.content ? handed.content : [{ type: "text", text }];'
    printf '%s\n' 'const session = ['
    printf '%s\n' '  { role: "user", content: [{ type: "text", text: "read it" }] },'
    printf '%s\n' '  { role: "assistant", content: [{ type: "text", text: "reading" }] },'
    printf '%s\n' '  { role: "toolResult", toolCallId: "call_1", toolName: "ctx_read", content: kept },'
    printf '%s\n' '];'
    printf '%s\n' 'const ask = async (after) => {'
    printf '%s\n' '  const messages = JSON.parse(JSON.stringify(session));'
    printf '%s\n' '  for (let i = 0; i < after; i += 1) messages.push({ role: "assistant", content: [{ type: "text", text: "turn" }] });'
    printf '%s\n' '  const answer = await handlers.get("context")({ messages });'
    printf '%s\n' '  return { out: answer && answer.messages ? answer.messages : messages, session: messages };'
    printf '%s\n' '};'
    printf '%s\n' 'const line = (m) => (m && m.content && m.content[0] && m.content[0].text) || "";'
    printf '%s\n' 'const young = await ask(turns > 0 ? turns - 1 : 0);'
    printf '%s\n' 'const aged = await ask(turns);'
    printf '%s\n' 'process.stdout.write(`YOUNG: ${young.out === young.session ? "whole" : "changed"}\n`);'
    printf '%s\n' 'process.stdout.write(`AGED: ${line(aged.out[2])}\n`);'
    printf '%s\n' 'process.stdout.write(`TRANSCRIPT: ${line(aged.session[2]) === text ? "kept" : "lost"}\n`);'
  } > "$harness"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_AGE_TURNS=3 LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$ext" > "$d/out.txt" 2>&1 \
    || fail "the extension exited non-zero on an aged result: $(head -3 "$d/out.txt")"
  young=$(grep -m1 '^YOUNG:' "$d/out.txt" || true)
  aged=$(grep -m1 '^AGED:' "$d/out.txt" || true)
  assert_eq "YOUNG: whole" "$young" "a result one turn short of the age is handed over exactly as it stands"
  assert_contains "$aged" 'LOOP-AGED-RESULT' "a result older than the age leaves the request under a line that says so"
  assert_contains "$aged" "$file" "and that line names the path the result was read from"
  assert_contains "$aged" "$size" "and the size it had"
  assert_contains "$aged" 'lines:1-' "and the call that reads a range of it again"
  assert_contains "$(cat "$d/out.txt")" 'TRANSCRIPT: kept' \
    "the session's own messages still hold the whole result, so an evidence check can read it"
  assert_contains "$(cat "$record" 2>/dev/null || true)" 'LOOP-TOOL-RESULT-AGE: ctx_read chars=' \
    "and what it withheld is recorded beside the child's event stream"
  # `0` is the arm that leaves the request exactly as the session holds it: a project that records no age is not a child
  # whose results silently vanish.
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_TOOL_RESULT_AGE_TURNS=0 LOOP_TOOL_RESULT_TRIM_RECORD="$d/off.log" \
    node "$harness" "$file" "$ext" > "$d/off.txt" 2>&1 \
    || fail "the extension exited non-zero with the age rule off: $(head -3 "$d/off.txt")"
  off=$(grep -m1 '^AGED:' "$d/off.txt" || true)
  assert_not_contains "$off" 'LOOP-AGED-RESULT' "with no age recorded every request stands as the session holds it"
  return 0
}
